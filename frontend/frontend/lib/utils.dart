import 'dart:convert';

import 'package:flutter/material.dart';

import 'models.dart';

/// Penjelasan otomatis berdasarkan ambang confidence (Fitur 1).
String explanationFor(AnalysisResult r) {
  final c = r.confidence * 100;
  final l = r.sentiment.toLowerCase();
  if (c >= 80) {
    return 'Model menemukan indikator kata yang kuat dan konsisten mengarah pada sentimen $l.';
  }
  if (c >= 60) {
    return 'Kalimat cenderung bersentimen $l, meskipun terdapat beberapa kata netral/penyeimbang.';
  }
  return 'Sentimen kalimat ini cukup ambigu atau mengandung makna ganda/sarkasme. Disarankan untuk meninjau konteks kalimat.';
}

String confidenceLevel(double c) =>
    c >= 0.8 ? 'Sangat Yakin' : (c >= 0.6 ? 'Cukup Yakin' : 'Ambigu');

String pct(double v) => '${(v * 100).toStringAsFixed(0)}%';

/// Pecah teks asli jadi span dengan sorotan kata pemicu (Fitur 4).
/// Urutan, kapitalisasi, dan tanda baca asli dipertahankan.
List<InlineSpan> highlightSpans(String text, List<KeywordImpact> kws, TextStyle base) {
  final map = {for (final k in kws) k.word.toLowerCase(): k.impact};
  final spans = <InlineSpan>[];
  final re = RegExp(r'\w+', unicode: true);
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) {
      spans.add(TextSpan(text: text.substring(last, m.start), style: base));
    }
    final w = m.group(0)!;
    final impact = map[w.toLowerCase()];
    if (impact == null) {
      spans.add(TextSpan(text: w, style: base));
    } else {
      final pos = impact == 'positive';
      spans.add(TextSpan(
        text: w,
        style: base.copyWith(
          fontWeight: FontWeight.bold,
          color: pos ? const Color(0xFF065F46) : const Color(0xFF991B1B),
          backgroundColor: pos ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
        ),
      ));
    }
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last), style: base));
  return spans;
}

String _csvCell(String v) => '"${v.replaceAll('"', '""')}"';

/// CSV UTF-8 (dengan BOM agar Excel membaca Unicode) - Fitur 3.
String buildCsv(List<AnalysisResult> rs) {
  final b = StringBuffer('\uFEFF');
  b.writeln('No,Teks_Asli,Teks_Bersih,Prediksi_Sentimen,Confidence_Score,Kata_Pemicu');
  for (var i = 0; i < rs.length; i++) {
    final r = rs[i];
    b.writeln([
      '${i + 1}',
      _csvCell(r.text.replaceAll(RegExp(r'\s*\n\s*'), ' ')),
      _csvCell(r.preprocessing.cleaned),
      _csvCell(r.sentiment),
      r.confidence.toStringAsFixed(4),
      _csvCell(r.keywords.map((k) => k.word).join('; ')),
    ].join(','));
  }
  return b.toString();
}

String buildSummaryText(List<AnalysisResult> rs) {
  final c = countSentiments(rs);
  final t = rs.length;
  String line(String s) =>
      '$s: ${c[s]} (${t == 0 ? 0 : (c[s]! * 100 / t).toStringAsFixed(1)}%)';
  final b = StringBuffer()
    ..writeln('LAPORAN ANALISIS SENTIMEN - SentiKampus')
    ..writeln('Tanggal: ${DateTime.now().toString().substring(0, 16)}')
    ..writeln('Total teks: $t')
    ..writeln(line('Positif'))
    ..writeln(line('Netral'))
    ..writeln(line('Negatif'))
    ..writeln('')
    ..writeln('RINCIAN:');
  for (var i = 0; i < rs.length; i++) {
    final r = rs[i];
    b.writeln('${i + 1}. [${r.sentiment} ${pct(r.confidence)}] ${r.text.replaceAll('\n', ' ')}');
  }
  return b.toString();
}

List<int> utf8Bytes(String s) => utf8.encode(s);
