import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';

import '../file_saver.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';

void haptic() => HapticFeedback.lightImpact();

/// Getar horizontal 300ms saat [trigger] bertambah (state error input kosong).
class ShakeWidget extends StatefulWidget {
  final Widget child;
  final int trigger;
  const ShakeWidget({super.key, required this.child, required this.trigger});
  @override
  State<ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<ShakeWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 300));

  @override
  void didUpdateWidget(covariant ShakeWidget old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) => Transform.translate(
            offset: Offset(math.sin(_c.value * math.pi * 6) * 8 * (1 - _c.value), 0),
            child: child),
      );
}

/// Skeleton shimmer 800ms loop saat menunggu API.
class ShimmerSkeleton extends StatelessWidget {
  final int rows;
  const ShimmerSkeleton({super.key, this.rows = 1});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget box(double h) => Container(
        height: h,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)));
    return Shimmer.fromColors(
      period: const Duration(milliseconds: 800),
      baseColor: dark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
      highlightColor: dark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
      child: Column(children: [
        box(150),
        for (var i = 0; i < rows; i++) box(64),
      ]),
    );
  }
}

class SentimentBadge extends StatelessWidget {
  final String sentiment;
  const SentimentBadge(this.sentiment, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = SentimentStyle.of(sentiment, Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: s.background, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: s.accent.withValues(alpha: 0.5))),
      child: Text(sentiment,
          style: TextStyle(color: s.text, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

/// Kartu hasil lengkap: Fitur 1 (confidence), 4 (highlighter), 5 (preprocessing).
class ResultCard extends StatefulWidget {
  final AnalysisResult result;
  const ResultCard(this.result, {super.key});
  @override
  State<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<ResultCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 350))..forward();
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide =
      Tween(begin: const Offset(0, 20), end: Offset.zero).animate(_fade);
  late final Animation<double> _scale = Tween(begin: 0.8, end: 1.0)
      .animate(CurvedAnimation(parent: _c, curve: Curves.elasticOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final theme = Theme.of(context);
    final st = SentimentStyle.of(r.sentiment, theme.brightness);
    final body = TextStyle(color: st.text, fontSize: 14, height: 1.5);

    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Opacity(
          opacity: _fade.value,
          child: Transform.translate(offset: _slide.value, child: child)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: st.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: st.accent.withValues(alpha: 0.5))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ScaleTransition(scale: _scale, child: Icon(st.icon, size: 52, color: st.accent)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.sentiment.toUpperCase(),
                    style: TextStyle(color: st.text, fontSize: 22, fontWeight: FontWeight.w800)),
                Text(confidenceLevel(r.confidence),
                    style: TextStyle(color: st.text, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
            Text(pct(r.confidence),
                style: TextStyle(color: st.text, fontSize: 24, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 12),
          // Animated progress bar 0% -> nilai akhir, 500ms
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: r.confidence),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOut,
            builder: (_, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: v, minHeight: 10,
                  backgroundColor: st.accent.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation(st.accent)),
            ),
          ),
          const SizedBox(height: 12),
          Text(explanationFor(r), style: body),
          const SizedBox(height: 8),
          _tile(
            title: 'Rincian probabilitas kelas',
            textColor: st.text,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                  kSentiments
                      .where(r.probabilities.containsKey)
                      .map((k) => '$k ${pct(r.probabilities[k]!)}')
                      .join('  |  '),
                  style: body.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
          Divider(height: 24, color: st.accent.withValues(alpha: 0.3)),
          Text('Kata yang memengaruhi',
              style: body.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: theme.colorScheme.surface, borderRadius: BorderRadius.circular(12)),
            child: Text.rich(TextSpan(
                children: highlightSpans(r.text, r.keywords,
                    TextStyle(color: theme.colorScheme.onSurface, fontSize: 15, height: 1.6)))),
          ),
          const SizedBox(height: 6),
          Text('Sorotan hijau menandakan kata berkontribusi positif, merah berkontribusi negatif.',
              style: body.copyWith(fontSize: 12)),
          const SizedBox(height: 4),
          _tile(
            title: 'Lihat Tahapan Pembersihan Teks (NLP Pipeline)',
            textColor: st.text,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _step('1. Teks Asli', r.text, body),
              _step('2. Case Folding & Cleaning', r.preprocessing.cleaned, body),
              _step('3. Stopword Removal', r.preprocessing.noStopwords, body),
              _step('4. Stemming / Token Akhir', r.preprocessing.stemmed, body),
              Text('Catatan: tahapan ini bersifat edukatif; model membaca teks mentah dengan TF-IDF.',
                  style: body.copyWith(fontSize: 11, fontStyle: FontStyle.italic)),
              const SizedBox(height: 8),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tile({required String title, required Color textColor, required Widget child}) =>
      Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: textColor,
          collapsedIconColor: textColor,
          title: Text(title,
              style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w700)),
          children: [child],
        ),
      );

  Widget _step(String t, String v, TextStyle body) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: body.copyWith(fontWeight: FontWeight.w700, fontSize: 12)),
          SelectableText(v.isEmpty ? '-' : v, style: body),
        ]),
      );
}

/// Ringkasan 4 metrik (Fitur 3).
class SummaryStrip extends StatelessWidget {
  final List<AnalysisResult> results;
  const SummaryStrip(this.results, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = countSentiments(results);
    final t = results.length;
    final b = Theme.of(context).brightness;
    Widget cell(String label, int n, Color color) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Column(children: [
                Text('$n', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
                Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                if (label != 'Total')
                  Text(t == 0 ? '0%' : '${(n * 100 / t).toStringAsFixed(0)}%',
                      style: const TextStyle(fontSize: 11)),
              ]),
            ),
          ),
        );
    return Row(children: [
      cell('Total', t, Theme.of(context).colorScheme.primary),
      const SizedBox(width: 8),
      cell('Positif', c['Positif']!, SentimentStyle.of('Positif', b).text),
      const SizedBox(width: 8),
      cell('Netral', c['Netral']!, SentimentStyle.of('Netral', b).text),
      const SizedBox(width: 8),
      cell('Negatif', c['Negatif']!, SentimentStyle.of('Negatif', b).text),
    ]);
  }
}

/// Item daftar ringkas: nomor, kutipan, badge, confidence.
class ResultListTile extends StatelessWidget {
  final int index;
  final AnalysisResult result;
  const ResultListTile({super.key, required this.index, required this.result});
  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            haptic();
            showResultDetail(context, result);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                SizedBox(width: 28, child: Text('$index', style: const TextStyle(fontWeight: FontWeight.w700))),
                Expanded(child: Text(result.text, maxLines: 2, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  SentimentBadge(result.sentiment),
                  const SizedBox(height: 2),
                  Text(pct(result.confidence), style: const TextStyle(fontSize: 11)),
                ]),
              ]),
            ),
          ),
        ),
      );
}

void showResultDetail(BuildContext context, AnalysisResult r) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false, initialChildSize: 0.85, maxChildSize: 0.95,
      builder: (_, sc) => ListView(
          controller: sc, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [ResultCard(r)]),
    ),
  );
}

/// Action sheet ekspor (Fitur 3).
void showExportSheet(BuildContext context, List<AnalysisResult> results) {
  if (results.isEmpty) return;
  final messenger = ScaffoldMessenger.of(context);
  Future<void> shareFile(String name, String mime, String content) async {
    try {
      final bytes = utf8Bytes(content);
      if (kIsWeb) {
        await downloadBytes(name, mime, bytes);
        messenger.showSnackBar(SnackBar(content: Text('$name diunduh ke folder Downloads.')));
        return;
      }
      await Share.shareXFiles(
        [XFile.fromData(Uint8List.fromList(bytes), mimeType: mime, name: name)],
        fileNameOverrides: [name],
        subject: 'Hasil Analisis Sentimen',
      );
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Gagal menyimpan/membagikan file.')));
    }
  }

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          minVerticalPadding: 14,
          leading: const Icon(Icons.copy_rounded),
          title: const Text('Salin ringkasan teks'),
          onTap: () async {
            Navigator.pop(ctx);
            await Clipboard.setData(ClipboardData(text: buildSummaryText(results)));
            messenger.showSnackBar(const SnackBar(content: Text('Ringkasan disalin ke clipboard.')));
          },
        ),
        ListTile(
          minVerticalPadding: 14,
          leading: const Icon(Icons.description_outlined),
          title: Text(kIsWeb ? 'Unduh laporan (.txt)' : 'Bagikan laporan (.txt)'),
          onTap: () {
            Navigator.pop(ctx);
            shareFile('sentikampus_laporan.txt', 'text/plain', buildSummaryText(results));
          },
        ),
        ListTile(
          minVerticalPadding: 14,
          leading: const Icon(Icons.table_chart_outlined),
          title: Text(kIsWeb ? 'Unduh CSV (.csv)' : 'Bagikan CSV (.csv)'),
          onTap: () {
            Navigator.pop(ctx);
            shareFile('sentikampus_hasil.csv', 'text/csv', buildCsv(results));
          },
        ),
      ]),
    ),
  );
}
