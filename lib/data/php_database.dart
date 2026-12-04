import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class PhpDatabase {
  final http.Client _client;

  PhpDatabase({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>?> readSnapshot({
    required String endpoint,
    required String token,
  }) async {
    final response = await _client
        .get(Uri.parse(endpoint), headers: _headers(token))
        .timeout(const Duration(seconds: 10));
    _checkResponse(response);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final snapshot = body['snapshot'];
    if (snapshot == null) return null;
    if (snapshot is! Map<String, dynamic>) {
      throw const FormatException('Format data dari server tidak valid.');
    }
    return snapshot;
  }

  Future<void> writeSnapshot({
    required String endpoint,
    required String token,
    required Map<String, dynamic> snapshot,
  }) async {
    final response = await _client
        .put(
          Uri.parse(endpoint),
          headers: _headers(token),
          body: jsonEncode({'snapshot': snapshot}),
        )
        .timeout(const Duration(seconds: 10));
    _checkResponse(response);
  }

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  void _checkResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'Server PHP mengembalikan HTTP ${response.statusCode}.';
      try {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic> && body['error'] is String) {
          message = body['error'] as String;
        }
      } on FormatException {
        // Keep the HTTP status when the server does not return JSON.
      }
      throw Exception(message);
    }
  }

  void close() => _client.close();
}
