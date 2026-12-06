import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  static const _kTheme = 'theme_mode';
  static const _kHistory = 'history_v2';
  static const maxHistory = 200;

  final ApiService api = ApiService();
  SharedPreferences? _prefs;
  Timer? _timer;

  ThemeMode themeMode = ThemeMode.system;
  List<AnalysisResult> history = [];
  bool? apiOnline; // null = sedang memeriksa

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final t = _prefs!.getString(_kTheme);
    themeMode = ThemeMode.values.firstWhere((m) => m.name == t,
        orElse: () => ThemeMode.system);
    final h = _prefs!.getString(_kHistory);
    if (h != null) {
      try {
        history = AnalysisResult.decodeList(h);
      } catch (_) {
        history = [];
      }
    }
    checkApi();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => checkApi());
  }

  Future<void> checkApi() async {
    final ok = await api.health();
    if (ok != apiOnline) {
      apiOnline = ok;
      notifyListeners();
    }
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _prefs?.setString(_kTheme, m.name);
    notifyListeners();
  }

  /// Ketuk cepat di AppBar: balik terang <-> gelap berdasarkan tampilan saat ini.
  void toggleTheme(Brightness current) =>
      setThemeMode(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);

  void addHistory(List<AnalysisResult> items) {
    history = [...items.reversed, ...history].take(maxHistory).toList();
    _persist();
    notifyListeners();
  }

  void clearHistory() {
    history = [];
    _persist();
    notifyListeners();
  }

  void _persist() =>
      _prefs?.setString(_kHistory, AnalysisResult.encodeList(history));

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
