import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'screens/analyze_screen.dart';
import 'screens/history_screen.dart';
import 'screens/upload_screen.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const SentiKampusApp()));
}

class SentiKampusApp extends StatelessWidget {
  const SentiKampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppState, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SentiKampus',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppState>();
    final dark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SentiKampus',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
        actions: [
          _StatusBadge(online: state.apiOnline, onTap: state.checkApi),
          IconButton(
            tooltip: dark ? 'Mode terang' : 'Mode gelap',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: () {
              haptic();
              state.toggleTheme(theme.brightness);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: IndexedStack(index: index, children: const [
              AnalyzeScreen(),
              UploadScreen(),
              HistoryScreen(),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          haptic();
          setState(() => index = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.psychology_alt_outlined), selectedIcon: Icon(Icons.psychology_alt_rounded), label: 'Analisis'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart_rounded), label: 'Unggah & Dashboard'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history_rounded), label: 'Riwayat'),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool? online;
  final VoidCallback onTap;
  const _StatusBadge({required this.online, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = online == null
        ? const Color(0xFF64748B)
        : (online! ? const Color(0xFF059669) : const Color(0xFFDC2626));
    final label = online == null ? 'Cek...' : (online! ? 'Online' : 'Offline');
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 9, color: color),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface)),
        ]),
      ),
    );
  }
}
