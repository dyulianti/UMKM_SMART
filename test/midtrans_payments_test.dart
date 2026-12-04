import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:umkm_smart_assistant/data/midtrans_payments.dart';

void main() {
  test(
    'creates an order using server-calculated total and parses redirect',
    () async {
      late http.Request request;
      final payments = MidtransPayments(
        client: MockClient((value) async {
          request = value;
          return http.Response(
            jsonEncode({
              'order_id': 'PAY-123',
              'redirect_url': 'https://app.sandbox.midtrans.com/snap/v3/token',
            }),
            201,
          );
        }),
      );
      addTearDown(payments.close);

      final order = await payments.create(
        endpoint: 'https://example.test/umkm/api.php',
        token: 'test-token',
        items: const [
          {'productId': 'p1', 'quantity': 2},
        ],
      );

      expect(request.url.path, '/umkm/payment.php');
      expect(request.url.queryParameters['action'], 'create');
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {
        'items': [
          {'productId': 'p1', 'quantity': 2},
        ],
      });
      expect(order.orderId, 'PAY-123');
      expect(order.redirectUrl.host, 'app.sandbox.midtrans.com');
    },
  );

  test('reads payment status and server payment history', () async {
    final payments = MidtransPayments(
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer test-token');
        if (request.url.queryParameters['action'] == 'status') {
          expect(request.url.queryParameters['order_id'], 'PAY-123');
          return http.Response(
            jsonEncode({
              'order_id': 'PAY-123',
              'amount': 50000,
              'status': 'settlement',
              'payment_type': 'dana',
              'created_at': '2026-12-01T10:00:00+00:00',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'payments': [
              {
                'order_id': 'PAY-123',
                'amount': 50000,
                'status': 'settlement',
                'payment_type': 'dana',
                'created_at': '2026-12-01T10:00:00+00:00',
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(payments.close);

    final status = await payments.status(
      endpoint: 'https://example.test/umkm/api.php',
      token: 'test-token',
      orderId: 'PAY-123',
    );
    final history = await payments.history(
      endpoint: 'https://example.test/umkm/api.php',
      token: 'test-token',
    );

    expect(status.status, 'settlement');
    expect(history.single.paymentType, 'dana');
    expect(history.single.amount, 50000);
  });

  test(
    'rejects API endpoints that cannot route to the payment endpoint',
    () async {
      final payments = MidtransPayments(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(payments.close);

      await expectLater(
        payments.history(endpoint: 'https://example.test/api', token: 'token'),
        throwsA(isA<FormatException>()),
      );
    },
  );
}
