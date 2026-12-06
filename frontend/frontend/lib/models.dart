import 'dart:convert';

class KeywordImpact {
  final String word;
  final String impact; // 'positive' | 'negative'
  final double weight;
  const KeywordImpact(this.word, this.impact, this.weight);

  factory KeywordImpact.fromJson(Map<String, dynamic> j) => KeywordImpact(
      j['word'] as String, j['impact'] as String, (j['weight'] as num).toDouble());
  Map<String, dynamic> toJson() => {'word': word, 'impact': impact, 'weight': weight};
}

class Preprocessing {
  final String cleaned, noStopwords, stemmed;
  const Preprocessing(this.cleaned, this.noStopwords, this.stemmed);

  factory Preprocessing.fromJson(Map<String, dynamic> j) => Preprocessing(
      j['cleaned'] as String? ?? '',
      j['no_stopwords'] as String? ?? '',
      j['stemmed'] as String? ?? '');
  Map<String, dynamic> toJson() =>
      {'cleaned': cleaned, 'no_stopwords': noStopwords, 'stemmed': stemmed};
}

class AnalysisResult {
  final String text;
  final String sentiment; // Positif | Netral | Negatif
  final double confidence; // 0..1
  final Map<String, double> probabilities;
  final List<KeywordImpact> keywords;
  final Preprocessing preprocessing;
  final DateTime createdAt;

  AnalysisResult({
    required this.text,
    required this.sentiment,
    required this.confidence,
    required this.probabilities,
    required this.keywords,
    required this.preprocessing,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory AnalysisResult.fromJson(Map<String, dynamic> j) => AnalysisResult(
        text: j['text'] as String,
        sentiment: j['sentiment'] as String,
        confidence: (j['confidence'] as num).toDouble(),
        probabilities: (j['probabilities'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
        keywords: ((j['keywords'] as List?) ?? [])
            .map((e) => KeywordImpact.fromJson(e as Map<String, dynamic>))
            .toList(),
        preprocessing: Preprocessing.fromJson(
            (j['preprocessing'] as Map<String, dynamic>?) ?? {}),
        createdAt: j['created_at'] != null
            ? DateTime.tryParse(j['created_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'text': text,
        'sentiment': sentiment,
        'confidence': confidence,
        'probabilities': probabilities,
        'keywords': keywords.map((e) => e.toJson()).toList(),
        'preprocessing': preprocessing.toJson(),
        'created_at': createdAt.toIso8601String(),
      };

  static String encodeList(List<AnalysisResult> l) =>
      jsonEncode(l.map((e) => e.toJson()).toList());
  static List<AnalysisResult> decodeList(String s) => (jsonDecode(s) as List)
      .map((e) => AnalysisResult.fromJson(e as Map<String, dynamic>))
      .toList();
}

const kSentiments = ['Positif', 'Netral', 'Negatif'];

Map<String, int> countSentiments(List<AnalysisResult> r) {
  final m = {for (final s in kSentiments) s: 0};
  for (final x in r) {
    m[x.sentiment] = (m[x.sentiment] ?? 0) + 1;
  }
  return m;
}
