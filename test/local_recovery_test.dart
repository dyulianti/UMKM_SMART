import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:umkm_smart_assistant/main.dart';
import 'test_data.dart';

void main() {
  final now = DateTime(2026, 12, 4);
  late SharedPreferencesAsync prefs;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  Future<Map<String, dynamic>> savedFixture() async {
    final store = UmkmStore();
    seedTestData(store);
    store.setTarget(5000000);
    await store.saved;
    store.dispose();
    return jsonDecode((await prefs.getString(UmkmStore.storageKey))!)
        as Map<String, dynamic>;
  }

  test(
    'plugin initialization failure is reported and can be retried',
    () async {
      SharedPreferencesAsyncPlatform.instance = null;
      final store = UmkmStore();
      await store.load();
      expect(store.loadFailed, isTrue);
      expect(store.storageError, contains('SharedPreferencesAsyncPlatform'));
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await store.load();
      expect(store.loadFailed, isFalse);
      store.dispose();
    },
  );

  test('retry save cannot overwrite unreadable business data', () async {
    const raw = '{broken';
    await prefs.setString(UmkmStore.storageKey, raw);
    final store = UmkmStore();
    await store.load();
    store.retrySave();
    store.setTarget(7000000);
    await store.saved;
    expect(await prefs.getString(UmkmStore.storageKey), raw);
    expect(store.loadFailed, isTrue);
    store.dispose();
  });

  test('reads legacy settings and lossless numeric values', () async {
    final snapshot = await savedFixture();
    snapshot.remove('isDemo');
    snapshot.remove('monthlyTarget');
    snapshot['version'] = '3';
    snapshot['autoResetMonths'] = '0';
    snapshot['products'][0]['price'] = '25000';
    snapshot['products'][0]['stock'] = 24.0;
    await prefs.setString(UmkmStore.storageKey, jsonEncode(snapshot));
    final store = UmkmStore();
    await store.load();
    expect(store.loadFailed, isFalse);
    expect(store.productById('p1')!.price, 25000);
    expect(store.productById('p1')!.stock, 24);
    expect(store.monthlyTarget, 5000000);
    store.dispose();
  });

  test('invalid financial values are retained instead of rounded', () async {
    final snapshot = await savedFixture();
    snapshot['products'][0]['price'] = 12.5;
    final raw = jsonEncode(snapshot);
    await prefs.setString(UmkmStore.storageKey, raw);
    final store = UmkmStore();
    await store.load();
    expect(store.loadFailed, isTrue);
    expect(store.products, isEmpty);
    expect(await prefs.getString(UmkmStore.storageKey), raw);
    store.dispose();
  });

  test(
    'recovery preserves original bytes and starts empty after reopening',
    () async {
      const raw = '{broken-data';
      await prefs.setString(UmkmStore.storageKey, raw);
      await prefs.setString(UmkmStore.apiEndpointKey, 'https://example.test');
      await prefs.setString(UmkmStore.sessionUserKey, 'old-user');
      final store = UmkmStore(clock: () => now);
      await store.load();
      await store.recoverLocalData();
      expect(
        await prefs.getString(
          '${UmkmStore.recoveryBackupPrefix}${now.microsecondsSinceEpoch}',
        ),
        raw,
      );
      expect(await prefs.getString(UmkmStore.apiEndpointKey), isNull);
      final reopened = UmkmStore();
      await reopened.load();
      expect(reopened.loadFailed, isFalse);
      expect(reopened.isLoggedIn, isFalse);
      expect(reopened.users, isEmpty);
      expect(reopened.products, isEmpty);
      expect(reopened.sales, isEmpty);
      store.dispose();
      reopened.dispose();
    },
  );

  testWidgets('recovery requires confirmation and then opens login', (
    tester,
  ) async {
    await prefs.setString(UmkmStore.storageKey, '{broken');
    final store = UmkmStore(clock: () => now);
    await store.load();
    await tester.pumpWidget(UmkmSmartAssistant(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cadangkan & mulai ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Cadangkan dan mulai ulang?'), findsOneWidget);
    expect(await prefs.getString(UmkmStore.storageKey), '{broken');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Cadangkan & mulai ulang'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
