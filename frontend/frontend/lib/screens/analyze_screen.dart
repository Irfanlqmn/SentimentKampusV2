import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../api_service.dart';
import '../app_state.dart';
import '../models.dart';
import '../widgets/common.dart';

enum AnalyzeMode { single, batch }

class AnalyzeScreen extends StatefulWidget {
  const AnalyzeScreen({super.key});
  @override
  State<AnalyzeScreen> createState() => _AnalyzeScreenState();
}

class _AnalyzeScreenState extends State<AnalyzeScreen> {
  static const maxBatch = 50;
  static const samples = [
    'Pelayanan administrasi kampus sangat cepat dan ramah sekali!',
    'WiFi di perpustakaan sering putus saat jam sibuk, lambat dan error.',
    'Jadwal kuliah semester ini sudah diumumkan di website.',
    'Dosen sangat membantu dan materi mudah dipahami.',
    'Sistem pendaftaran sering error dan antrean sangat panjang.',
  ];

  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  final _speech = SpeechToText();
  AnalyzeMode mode = AnalyzeMode.single;
  bool loading = false, listening = false, speechReady = false;
  String? validationError;
  int shake = 0;
  String _textBeforeListen = '';
  List<AnalysisResult> results = [];
  int resultKey = 0;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _speech.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  // Pemisah kalimat: titik/tanda tanya/tanda seru + spasi. Angka desimal
  // ("3.5") dan domain ("wifi.id") tidak terpisah karena tidak diikuti spasi.
  static final _sentenceSplit = RegExp(r'(?<=[.!?])\s+');
  static final _hasContent = RegExp(r'[\p{L}\p{N}]', unicode: true);

  List<String> get _lines => mode == AnalyzeMode.batch
      ? _ctrl.text
          .split('\n')
          .expand((line) => line.split(_sentenceSplit))
          .map((e) => e.trim())
          .where(_hasContent.hasMatch)
          .toList()
      : [_ctrl.text.trim()].where((e) => e.isNotEmpty).toList();

  void _setMode(AnalyzeMode m) {
    haptic();
    setState(() {
      mode = m;
      results = [];
      validationError = null;
    });
  }

  Future<void> _analyze() async {
    final state = context.read<AppState>();
    haptic();
    FocusScope.of(context).unfocus();
    if (listening) await _speech.stop();
    final lines = _lines;
    if (lines.isEmpty) {
      setState(() {
        validationError = mode == AnalyzeMode.single
            ? 'Masukkan teks terlebih dahulu.'
            : 'Masukkan minimal satu kalimat.';
        shake++;
      });
      return;
    }
    if (lines.length > maxBatch) {
      setState(() {
        validationError = 'Maksimal $maxBatch kalimat per pengujian (saat ini ${lines.length}).';
        shake++;
      });
      return;
    }
    setState(() {
      validationError = null;
      loading = true;
      results = [];
    });
    try {
      final out = mode == AnalyzeMode.single
          ? [await state.api.predict(lines.first)]
          : await state.api.predictBatch(lines);
      state.addHistory(out);
      if (!mounted) return;
      setState(() {
        results = out;
        resultKey++;
      });
    } on ApiException catch (e) {
      _showError(e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFB91C1C),
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        action: SnackBarAction(
            label: 'Coba Lagi', textColor: Colors.white, onPressed: _analyze),
      ));
  }

  Future<void> _toggleMic() async {
    haptic();
    if (listening) {
      await _speech.stop();
      setState(() => listening = false);
      return;
    }
    if (!speechReady) {
      speechReady = await _speech.initialize(
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted) {
            setState(() => listening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => listening = false);
        },
      );
    }
    if (!speechReady) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Izin mikrofon / pengenalan suara tidak tersedia. '
              'Aktifkan izin mikrofon di pengaturan perangkat.')));
      return;
    }
    _textBeforeListen = _ctrl.text.isEmpty ? '' : '${_ctrl.text.trimRight()} ';
    setState(() => listening = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        partialResults: true,
        localeId: 'id_ID',
        pauseFor: const Duration(milliseconds: 2500),
        listenFor: const Duration(minutes: 1),
      ),
      onResult: (r) {
        _ctrl.text = _textBeforeListen + r.recognizedWords;
        _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final batch = mode == AnalyzeMode.batch;
    final lineCount = _lines.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<AnalyzeMode>(
          style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
          segments: const [
            ButtonSegment(value: AnalyzeMode.single, label: Text('Teks Tunggal'), icon: Icon(Icons.notes_rounded)),
            ButtonSegment(value: AnalyzeMode.batch, label: Text('Multi-Teks (Batch)'), icon: Icon(Icons.format_list_numbered_rounded)),
          ],
          selected: {mode},
          onSelectionChanged: (s) => _setMode(s.first),
        ),
        const SizedBox(height: 16),
        if (batch)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Masukkan beberapa kalimat. Setiap kalimat dipisahkan otomatis oleh baris baru (Enter) atau tanda titik (.).',
                style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75), fontSize: 13)),
          ),
        ShakeWidget(
          trigger: shake,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: validationError != null
                      ? const Color(0xFFDC2626)
                      : (_focus.hasFocus ? cs.primary : cs.outline),
                  width: _focus.hasFocus ? 2 : 1),
              color: cs.surface,
            ),
            child: Column(children: [
              TextField(
                controller: _ctrl,
                focusNode: _focus,
                minLines: batch ? 6 : 3,
                maxLines: batch ? 12 : 6,
                textInputAction: batch ? TextInputAction.newline : TextInputAction.done,
                decoration: InputDecoration(
                  hintText: batch
                      ? 'Tulis beberapa kalimat, pisahkan dengan Enter atau titik...'
                      : 'Tulis ulasan atau komentar tentang kampus...',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
                child: Row(children: [
                  AnimatedOpacity(
                    opacity: _ctrl.text.isEmpty ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: IconButton(
                      tooltip: 'Hapus teks',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _ctrl.text.isEmpty
                          ? null
                          : () {
                              haptic();
                              _ctrl.clear();
                              setState(() => results = []);
                            },
                    ),
                  ),
                  const Spacer(),
                  Text(
                      batch
                          ? '$lineCount/$maxBatch kalimat'
                          : '${_ctrl.text.length} karakter',
                      style: TextStyle(
                          fontSize: 12,
                          color: batch && lineCount > maxBatch
                              ? const Color(0xFFDC2626)
                              : cs.onSurface.withValues(alpha: 0.7))),
                  const SizedBox(width: 4),
                  _MicButton(listening: listening, onTap: _toggleMic),
                ]),
              ),
            ]),
          ),
        ),
        if (listening)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Mendengarkan... Silakan berbicara (Bahasa Indonesia)',
                style: TextStyle(color: const Color(0xFFDC2626), fontWeight: FontWeight.w600)),
          ),
        if (validationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(validationError!,
                style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13)),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: samples.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              label: Text(samples[i].length > 34 ? '${samples[i].substring(0, 34)}…' : samples[i]),
              onPressed: () {
                haptic();
                final add = samples[i];
                setState(() {
                  _ctrl.text = batch && _ctrl.text.trim().isNotEmpty
                      ? '${_ctrl.text.trimRight()}\n$add'
                      : add;
                  validationError = null;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: loading ? null : _analyze,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: loading
                ? const SizedBox(
                    key: ValueKey('l'), width: 24, height: 24,
                    child: CircularProgressIndicator(strokeWidth: 3))
                : const Text('Analisis Sentimen', key: ValueKey('t')),
          ),
        ),
        const SizedBox(height: 20),
        if (loading) ShimmerSkeleton(rows: batch ? 3 : 0),
        if (!loading && results.isNotEmpty && !batch)
          ResultCard(results.first, key: ValueKey(resultKey)),
        if (!loading && results.isNotEmpty && batch) ...[
          Row(children: [
            const Expanded(
                child: Text('Hasil Batch',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            TextButton.icon(
              onPressed: () => showExportSheet(context, results),
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Ekspor'),
            ),
          ]),
          const SizedBox(height: 8),
          SummaryStrip(results),
          const SizedBox(height: 12),
          for (var i = 0; i < results.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ResultListTile(index: i + 1, result: results[i]),
            ),
        ],
      ],
    );
  }
}

class _MicButton extends StatefulWidget {
  final bool listening;
  final VoidCallback onTap;
  const _MicButton({required this.listening, required this.onTap});
  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 48,
        height: 48,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => IconButton(
            tooltip: widget.listening ? 'Hentikan' : 'Input suara',
            onPressed: widget.onTap,
            icon: Transform.scale(
              scale: widget.listening ? 1 + _c.value * 0.25 : 1,
              child: Icon(widget.listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: widget.listening ? const Color(0xFFDC2626) : null, size: 26),
            ),
          ),
        ),
      );
}
