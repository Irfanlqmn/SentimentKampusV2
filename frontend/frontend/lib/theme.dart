import 'package:flutter/material.dart';

class AppPalette {
  // Light
  static const lBg = Color(0xFFF8FAFC), lCard = Colors.white, lBorder = Color(0xFFE2E8F0);
  static const lPrimary = Color(0xFF1E3A8A), lSecondary = Color(0xFF0D9488), lText = Color(0xFF0F172A);
  // Dark
  static const dBg = Color(0xFF0B1120), dCard = Color(0xFF1E293B), dBorder = Color(0xFF334155);
  static const dPrimary = Color(0xFF60A5FA), dSecondary = Color(0xFF2DD4BF), dText = Color(0xFFF8FAFC);
}

/// Gaya semantik per sentimen (PRD 3.1). [text] dipilih agar kontras >= 4.5:1.
class SentimentStyle {
  final Color accent, background, text;
  final IconData icon;
  const SentimentStyle(this.accent, this.background, this.text, this.icon);

  static SentimentStyle of(String sentiment, Brightness b) {
    final dark = b == Brightness.dark;
    switch (sentiment) {
      case 'Positif':
        return SentimentStyle(
            dark ? const Color(0xFF10B981) : const Color(0xFF059669),
            dark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5),
            dark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46),
            Icons.sentiment_very_satisfied_rounded);
      case 'Negatif':
        return SentimentStyle(
            dark ? const Color(0xFFEF4444) : const Color(0xFFDC2626),
            dark ? const Color(0xFF7F1D1D) : const Color(0xFFFEF2F2),
            dark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
            Icons.sentiment_very_dissatisfied_rounded);
      default:
        return SentimentStyle(
            dark ? const Color(0xFF64748B) : const Color(0xFF475569),
            dark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
            dark ? const Color(0xFFE2E8F0) : const Color(0xFF334155),
            Icons.sentiment_neutral_rounded);
    }
  }
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final primary = dark ? AppPalette.dPrimary : AppPalette.lPrimary;
  final secondary = dark ? AppPalette.dSecondary : AppPalette.lSecondary;
  final bg = dark ? AppPalette.dBg : AppPalette.lBg;
  final card = dark ? AppPalette.dCard : AppPalette.lCard;
  final border = dark ? AppPalette.dBorder : AppPalette.lBorder;
  final text = dark ? AppPalette.dText : AppPalette.lText;

  final scheme = ColorScheme.fromSeed(seedColor: AppPalette.lPrimary, brightness: b)
      .copyWith(
    primary: primary,
    onPrimary: dark ? const Color(0xFF0B1120) : Colors.white,
    secondary: secondary,
    surface: card,
    onSurface: text,
    outline: border,
    outlineVariant: border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border)),
    ),
    appBarTheme: AppBarTheme(
      toolbarHeight: 64,
      backgroundColor: card,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: primary.withValues(alpha: 0.15),
      iconTheme: WidgetStateProperty.all(const IconThemeData(size: 24)),
      labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: border),
      labelStyle: TextStyle(color: text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 2)),
    ),
  );
}
