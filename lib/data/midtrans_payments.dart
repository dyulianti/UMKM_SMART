import 'dart:convert';

import 'package:http/http.dart' as http;

class MidtransOrder {
  final String orderId;
  final Uri redirectUrl;

  const MidtransOrder({required this.orderId, required this.redirectUrl});
}

class PaymentRecord {
  final String orderId, status, paymentType;
  final int amount;
  final DateTime createdAt;

  const PaymentRecord({
    required this.orderId,
    required this.status,
    required this.paymentType,
    required this.amount,
    required this.createdAt,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> json) => PaymentRecord(
    orderId: json['order_id'] as String,
    status: json['status'] as String,
    paymentType: json['payment_type'] as String? ?? '',
    amount: json['amount'] as int,
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}

class MidtransPayments {
  final http.Client _client;

  MidtransPayments({http.Client? client}) : _client = client ?? http.Client();

  Future<MidtransOrder> create({
    required String endpoint,
    required String token,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await _client
        .post(
          _actionUri(endpoint, 'create'),
          headers: _headers(token),
          body: jsonEncode({'items': items}),
        )
        .timeout(const Duration(seconds: 20));
    final body = _readBody(response);
    final redirectUrl = Uri.tryParse(body['redirect_url'] as String? ?? '');
    final orderId = body['order_id'];
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        orderId is! String ||
        redirectUrl == null ||
        redirectUrl.scheme != 'https') {
      throw _error(response, body);
    }
    return MidtransOrder(orderId: orderId, redirectUrl: redirectUrl);
  }

  Future<PaymentRecord> status({
    required String endpoint,
    required String token,
    required String orderId,
  }) async {
    final response = await _client
        .get(
          _actionUri(endpoint, 'status', {'order_id': orderId}),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 20));
    final body = _readBody(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _error(response, body);
    }
    return PaymentRecord.fromJson(body);
  }

  Future<List<PaymentRecord>> history({
    required String endpoint,
    required String token,
  }) async {
    final response = await _client
        .get(_actionUri(endpoint, 'history'), headers: _headers(token))
        .timeout(const Duration(seconds: 20));
    final body = _readBody(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _error(response, body);
    }
    final records = body['payments'];
    if (records is! List) {
      throw const FormatException('Format riwayat pembayaran tidak valid.');
    }
    return records
        .map((record) => PaymentRecord.fromJson(record as Map<String, dynamic>))
        .toList();
  }

  Uri _actionUri(String endpoint, String action, [Map<String, String>? query]) {
    final uri = Uri.parse(endpoint);
    final segments = [...uri.pathSegments];
    if (segments.isEmpty || segments.last != 'api.php') {
      throw const FormatException(
        'URL database harus mengarah ke api.php pada server yang sama dengan payment.php.',
      );
    }
    segments[segments.length - 1] = 'payment.php';
    return uri.replace(
      pathSegments: segments,
      queryParameters: {'action': action, ...?query},
    );
  }

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Map<String, dynamic> _readBody(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format respons pembayaran tidak valid.');
    }
    return decoded;
  }

  Exception _error(http.Response response, Map<String, dynamic> body) {
    final message = body['error'];
    return Exception(
      message is String
          ? message
          : 'Server pembayaran mengembalikan HTTP ${response.statusCode}.',
    );
  }

  void close() => _client.close();
}
