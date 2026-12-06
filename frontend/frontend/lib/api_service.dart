import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Ganti saat build: flutter run --dart-define=API_URL=http://10.0.2.2:8000
const String kApiUrl = String.fromEnvironment('API_URL',
    defaultValue: 'https://15240038-sentikampus-api.vercel.app');

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  final String baseUrl;
  ApiService([this.baseUrl = kApiUrl]);

  static const _timeout = Duration(seconds: 20);
  static const _headers = {'Content-Type': 'application/json'};

  Future<bool> health() async {
    try {
      final r = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 8));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    try {
      final r = await http
          .post(Uri.parse('$baseUrl$path'),
              headers: _headers, body: jsonEncode(body))
          .timeout(_timeout);
      if (r.statusCode != 200) {
        throw ApiException('Server membalas ${r.statusCode}.');
      }
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on TimeoutException {
      throw ApiException('Koneksi ke server timeout.');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server.');
    }
  }

  Future<AnalysisResult> predict(String text) async {
    final j = await _post('/predict', {'text': text});
    return AnalysisResult.fromJson(j as Map<String, dynamic>);
  }

  Future<List<AnalysisResult>> predictBatch(List<String> texts) async {
    final j = await _post('/predict-batch', {'texts': texts});
    return ((j as Map<String, dynamic>)['results'] as List)
        .map((e) => AnalysisResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
