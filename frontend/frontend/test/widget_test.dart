import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models.dart';
import 'package:frontend/utils.dart';

void main() {
  AnalysisResult mk(double c) => AnalysisResult(
        text: 'Halo, "dunia"',
        sentiment: 'Positif',
        confidence: c,
        probabilities: const {'Positif': 0.9, 'Netral': 0.05, 'Negatif': 0.05},
        keywords: const [],
        preprocessing: const Preprocessing('halo dunia', 'halo dunia', 'halo dunia'),
      );

  test('penjelasan mengikuti ambang confidence', () {
    expect(explanationFor(mk(0.9)), contains('kuat dan konsisten'));
    expect(explanationFor(mk(0.7)), contains('cenderung'));
    expect(explanationFor(mk(0.5)), contains('ambigu'));
  });

  test('CSV memakai kutip ganda dan header sesuai PRD', () {
    final csv = buildCsv([mk(0.9)]);
    expect(csv, contains('No,Teks_Asli,Teks_Bersih,Prediksi_Sentimen,Confidence_Score,Kata_Pemicu'));
    expect(csv, contains('"Halo, ""dunia"""'));
  });
}
