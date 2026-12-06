import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../widgets/common.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final h = s.history;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Tema Tampilan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      SegmentedButton<ThemeMode>(
        style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
        segments: const [
          ButtonSegment(value: ThemeMode.system, label: Text('Sistem'), icon: Icon(Icons.brightness_auto_rounded)),
          ButtonSegment(value: ThemeMode.light, label: Text('Terang'), icon: Icon(Icons.light_mode_rounded)),
          ButtonSegment(value: ThemeMode.dark, label: Text('Gelap'), icon: Icon(Icons.dark_mode_rounded)),
        ],
        selected: {s.themeMode},
        onSelectionChanged: (v) {
          haptic();
          s.setThemeMode(v.first);
        },
      ),
      const SizedBox(height: 24),
      Row(children: [
        const Expanded(
            child: Text('Riwayat Analisis',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        if (h.isNotEmpty) ...[
          TextButton.icon(
            onPressed: () => showExportSheet(context, h),
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Ekspor'),
          ),
          IconButton(
            tooltip: 'Hapus riwayat',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Hapus semua riwayat?'),
                  content: const Text('Tindakan ini tidak dapat dibatalkan.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                    FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus')),
                  ],
                ),
              );
              if (ok == true) s.clearHistory();
            },
          ),
        ],
      ]),
      const SizedBox(height: 8),
      if (h.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 32),
          child: Text('Belum ada riwayat. Hasil analisis akan tersimpan di sini.',
              textAlign: TextAlign.center),
        )
      else ...[
        SummaryStrip(h),
        const SizedBox(height: 12),
        for (var i = 0; i < h.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ResultListTile(index: i + 1, result: h[i]),
          ),
      ],
    ]);
  }
}
