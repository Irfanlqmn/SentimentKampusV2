import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_service.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});
  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  static const maxBytes = 5 * 1024 * 1024;
  static const maxRows = 1000;

  bool loading = false;
  String? fileName, error;
  List<AnalysisResult> results = [];
  String filter = 'Semua';

  Future<void> _pick() async {
    final state = context.read<AppState>();
    haptic();
    setState(() => error = null);
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt', 'csv'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;
    final f = picked.files.first;
    final ext = (f.extension ?? '').toLowerCase();

    if (ext != 'txt' && ext != 'csv') return _fail('Format harus .txt atau .csv.');
    if (f.size > maxBytes) return _fail('Ukuran file melebihi 5 MB.');
    if (f.bytes == null) return _fail('File tidak dapat dibaca.');

    String content;
    try {
      content = utf8.decode(f.bytes!, allowMalformed: true);
    } catch (_) {
      return _fail('File harus berkodekan UTF-8.');
    }
    if (content.startsWith('\uFEFF')) content = content.substring(1);
    content = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    List<String> texts;
    if (ext == 'txt') {
      texts = content.split('\n');
    } else {
      final firstLine = content.split('\n').first;
      final delim = (firstLine.contains(';') && !firstLine.contains(',')) ? ';' : ',';
      final rows = CsvToListConverter(
              eol: '\n', fieldDelimiter: delim, shouldParseNumbers: false)
          .convert(content);
      if (rows.isEmpty) return _fail('File CSV kosong.');
      int col = 0;
      if (rows.first.length > 1) {
        final c = await _chooseColumn(rows.first.map((e) => e.toString()).toList());
        if (c == null) return; // dibatalkan
        col = c;
      }
      // baris pertama dianggap header
      texts = rows.skip(1).map((r) => col < r.length ? r[col].toString() : '').toList();
    }

    texts = texts.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (texts.isEmpty) return _fail('Tidak ada baris teks yang valid.');
    if (texts.length > maxRows) {
      return _fail('Maksimal $maxRows baris (file berisi ${texts.length}).');
    }

    setState(() {
      loading = true;
      fileName = f.name;
      results = [];
      filter = 'Semua';
    });
    try {
      final out = await state.api.predictBatch(texts);
      state.addHistory(out);
      if (mounted) setState(() => results = out);
    } on ApiException catch (e) {
      _fail(e.message, retry: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _fail(String msg, {bool retry = false}) {
    if (!mounted) return;
    setState(() => error = msg);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFFB91C1C),
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      action: retry
          ? SnackBarAction(label: 'Coba Lagi', textColor: Colors.white, onPressed: _pick)
          : null,
    ));
  }

  Future<int?> _chooseColumn(List<String> headers) => showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Pilih kolom teks yang dianalisis'),
          children: [
            for (var i = 0; i < headers.length; i++)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(headers[i].isEmpty ? 'Kolom ${i + 1}' : headers[i]),
                ),
              ),
          ],
        ),
      );

  List<AnalysisResult> get _filtered =>
      filter == 'Semua' ? results : results.where((r) => r.sentiment == filter).toList();

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: loading ? null : _pick,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Icon(Icons.upload_file_rounded, size: 40, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(fileName ?? 'Pilih file .txt atau .csv',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('.txt: satu ulasan per baris  |  .csv: maks. 5 MB / 1.000 baris',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(error!, style: const TextStyle(color: Color(0xFFDC2626))),
        ),
      const SizedBox(height: 16),
      if (loading) const ShimmerSkeleton(rows: 3),
      if (!loading && results.isNotEmpty) ...[
        SummaryStrip(results),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              SizedBox(
                height: 200,
                child: PieChart(PieChartData(
                  centerSpaceRadius: 52,
                  sectionsSpace: 3,
                  pieTouchData: PieTouchData(touchCallback: (e, resp) {
                    if (e is FlTapUpEvent && resp?.touchedSection != null) {
                      final i = resp!.touchedSection!.touchedSectionIndex;
                      if (i >= 0 && i < kSentiments.length) {
                        haptic();
                        setState(() => filter = filter == kSentiments[i] ? 'Semua' : kSentiments[i]);
                      }
                    }
                  }),
                  sections: [
                    for (final s in kSentiments)
                      PieChartSectionData(
                        value: countSentiments(results)[s]!.toDouble(),
                        color: SentimentStyle.of(s, Brightness.light).accent,
                        radius: filter == s ? 36 : 28,
                        title: countSentiments(results)[s] == 0
                            ? ''
                            : '${(countSentiments(results)[s]! * 100 / results.length).toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                  ],
                )),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 12, children: [
                for (final s in kSentiments)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 10, height: 10,
                        decoration: BoxDecoration(
                            color: SentimentStyle.of(s, Brightness.light).accent,
                            shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(s, style: const TextStyle(fontSize: 12)),
                  ]),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final f in ['Semua', ...kSentiments])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: filter == f,
                      onSelected: (_) {
                        haptic();
                        setState(() => filter = f);
                      },
                    ),
                  ),
              ]),
            ),
          ),
          TextButton.icon(
            onPressed: () => showExportSheet(context, results),
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Ekspor ke CSV'),
          ),
        ]),
        const SizedBox(height: 8),
        for (var i = 0; i < _filtered.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ResultListTile(index: i + 1, result: _filtered[i]),
          ),
      ] else if (!loading)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text('Unggah file untuk melihat distribusi sentimen dalam grafik.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
        ),
    ]);
  }
}
