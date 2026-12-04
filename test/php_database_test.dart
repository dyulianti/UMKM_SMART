import 'test_data.dart';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:umkm_smart_assistant/data/php_database.dart';
import 'package:umkm_smart_assistant/main.dart';

void main() {
  test(
    'initializes an empty PHP database and persists later changes',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      Map<String, dynamic>? serverSnapshot;
      final requests = <String>[];
      final database = PhpDatabase(
        client: MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer test-token');
          requests.add(request.method);
          if (request.method == 'GET') {
            return Response(jsonEncode({'snapshot': serverSnapshot}), 200);
          }
          serverSnapshot =
              (jsonDecode(request.body) as Map<String, dynamic>)['snapshot']
                  as Map<String, dynamic>;
          return Response('{"saved":true}', 200);
        }),
      );
      final store = UmkmStore(database: database);
      seedTestData(store);

      await store.configureRemote(
        endpoint: 'https://example.test/api.php',
        token: 'test-token',
      );
      expect(serverSnapshot?['profile']['businessName'], 'Kafe Ayem');

      store.saveProduct(store.productById('p1')!.copyWith(price: 30000));
      await store.saved;

      expect(serverSnapshot?['products'][0]['price'], 30000);
      expect(requests, ['GET', 'PUT', 'PUT']);
      expect(store.storageError, isNull);
      store.dispose();
      database.close();
    },
  );
}
