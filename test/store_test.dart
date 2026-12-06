import 'test_data.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:umkm_smart_assistant/main.dart';

class _FakeOwnerCloudService implements OwnerCloudService {
  String? _uid;
  String? _email;
  String? _password;
  Map<String, dynamic>? snapshot;
  OwnerCloudException? authenticationFailure;
  OwnerCloudException? createFailure;

  @override
  String? get currentUserId => _uid;

  @override
  String? get currentUserEmail => _email;

  @override
  Future<String> createOwner(String email, String password) async {
    if (createFailure != null) throw createFailure!;
    if (_email != null) {
      throw const OwnerCloudException(
        'Email sudah terdaftar.',
        code: 'email-already-in-use',
      );
    }
    _uid = 'firebase-owner-1';
    _email = email.toLowerCase();
    _password = password;
    return _uid!;
  }

  @override
  Future<String> authenticateLegacyOwner(String email, String password) async {
    if (authenticationFailure != null) throw authenticationFailure!;
    if (_email == null) return createOwner(email, password);
    return signInOwner(email, password);
  }

  @override
  Future<String> signInOwner(String email, String password) async {
    if (_email != email.toLowerCase() || _password != password) {
      throw const OwnerCloudException(
        'Email atau kata sandi Firebase tidak sesuai.',
      );
    }
    return _uid!;
  }

  @override
  Future<Map<String, dynamic>?> readBusinessSnapshot(String ownerId) async =>
      ownerId == _uid ? snapshot : null;

  @override
  Future<void> writeBusinessSnapshot(
    String ownerId,
    Map<String, dynamic> value,
  ) async {
    if (ownerId != _uid) throw StateError('Unexpected Firebase owner ID.');
    snapshot = Map<String, dynamic>.from(value);
  }

  @override
  Future<void> signOut() async {
    _uid = null;
    _email = null;
    _password = null;
  }
}

void main() {
  final now = DateTime(2026, 10, 17, 14, 30);
  late UmkmStore store;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = UmkmStore(clock: () => now);
    seedTestData(store);
  });
  tearDown(() async {
    await store.saved;
    store.dispose();
  });

  test(
    'fresh installation registers an owner without example records',
    () async {
      final fresh = UmkmStore(clock: () => now);
      await fresh.load();
      expect(fresh.users, isEmpty);
      expect(fresh.products, isEmpty);
      expect(fresh.sales, isEmpty);
      expect(fresh.expenses, isEmpty);
      expect(fresh.isDemo, isFalse);
      await fresh.registerAccount(
        name: 'Rani',
        email: 'rani@contoh.com',
        username: 'rani',
        password: 'rahasia123',
        initialProfile: const BusinessProfile(
          businessName: 'Warung Rani',
          ownerName: 'Rani',
          category: 'Makanan',
          address: '',
          phone: '',
        ),
      );
      final reopened = UmkmStore(clock: () => now);
      await reopened.load();
      expect(reopened.isLoggedIn, isTrue);
      expect(reopened.currentUser?.email, 'rani@contoh.com');
      final stored = await SharedPreferencesAsync().getString(
        UmkmStore.storageKey,
      );
      expect(stored, isNot(contains('rahasia123')));
      expect(reopened.users.single.username, 'rani');
      expect(reopened.users.single.email, 'rani@contoh.com');
      expect(reopened.profile.businessName, 'Warung Rani');
      expect(reopened.products, isEmpty);
      expect(reopened.sales, isEmpty);
      expect(reopened.expenses, isEmpty);
      await reopened.logout();
      final loggedIn = await reopened.login(
        identifier: 'RANI@CONTOH.COM',
        password: 'rahasia123',
      );
      expect(loggedIn.id, reopened.currentUser?.id);
      await fresh.saved;
      fresh.dispose();
      reopened.dispose();
    },
  );

  test(
    'Firebase owner registration syncs data without password hashes',
    () async {
      final cloud = _FakeOwnerCloudService();
      final firstInstall = UmkmStore(clock: () => now, ownerCloud: cloud);
      await firstInstall.load();
      await firstInstall.registerAccount(
        name: 'Rani',
        email: 'rani@contoh.com',
        username: 'rani',
        password: 'rahasia123',
        initialProfile: const BusinessProfile(
          businessName: 'Warung Rani',
          ownerName: 'Rani',
          category: 'Makanan',
          address: '',
          phone: '',
        ),
      );
      firstInstall.saveProduct(
        const Product(
          id: 'rani-product',
          name: 'Kopi',
          category: 'Minuman',
          cost: 2000,
          price: 5000,
          stock: 10,
          minStock: 2,
        ),
      );
      await firstInstall.login(
        identifier: 'rani@contoh.com',
        password: 'rahasia123',
      );

      expect(cloud.snapshot?['profile']['businessName'], 'Warung Rani');
      expect(
        (cloud.snapshot?['products'] as List).single['id'],
        'rani-product',
      );
      expect(jsonEncode(cloud.snapshot), isNot(contains('passwordHash')));

      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final secondInstall = UmkmStore(clock: () => now, ownerCloud: cloud);
      await secondInstall.load();
      final restored = await secondInstall.login(
        identifier: 'rani@contoh.com',
        password: 'rahasia123',
      );

      expect(restored.email, 'rani@contoh.com');
      expect(restored.verifyPassword('rahasia123'), isTrue);
      expect(secondInstall.profile.businessName, 'Warung Rani');
      expect(secondInstall.productById('rani-product')?.stock, 10);
      await firstInstall.saved;
      await secondInstall.saved;
      firstInstall.dispose();
      secondInstall.dispose();
    },
  );

  test(
    'legacy owner login creates Firebase account and migrates snapshot',
    () async {
      final legacy = UmkmStore(clock: () => now);
      await legacy.load();
      await legacy.registerAccount(
        name: 'Dewi',
        email: 'dewi@contoh.com',
        username: 'dewi',
        password: 'passwordlama',
        initialProfile: const BusinessProfile(
          businessName: 'Toko Lama',
          ownerName: 'Dewi',
          category: 'Makanan',
          address: '',
          phone: '',
        ),
      );
      await legacy.saved;

      final cloud = _FakeOwnerCloudService();
      final migrated = UmkmStore(clock: () => now, ownerCloud: cloud);
      await migrated.load();
      await migrated.login(
        identifier: 'dewi@contoh.com',
        password: 'passwordlama',
      );

      expect(cloud.currentUserId, isNotNull);
      expect(cloud.snapshot?['profile']['businessName'], 'Toko Lama');
      expect(jsonEncode(cloud.snapshot), isNot(contains('passwordHash')));
      await legacy.saved;
      await migrated.saved;
      legacy.dispose();
      migrated.dispose();
    },
  );

  test(
    'local owner login stays available when Firebase is unreachable',
    () async {
      final legacy = UmkmStore(clock: () => now);
      await legacy.load();
      await legacy.registerAccount(
        name: 'Dewi',
        email: 'dewi@contoh.com',
        username: 'dewi',
        password: 'passwordlama',
      );
      await legacy.saved;

      final cloud =
          _FakeOwnerCloudService()
            ..authenticationFailure = const OwnerCloudException(
              'Periksa koneksi internet.',
              unavailable: true,
            );
      final offline = UmkmStore(clock: () => now, ownerCloud: cloud);
      await offline.load();
      final owner = await offline.login(
        identifier: 'dewi@contoh.com',
        password: 'passwordlama',
      );

      expect(owner.role, 'Pemilik');
      expect(offline.isLoggedIn, isTrue);
      expect(
        offline.storageError,
        contains('data lokal tetap dapat digunakan'),
      );
      await legacy.saved;
      await offline.saved;
      legacy.dispose();
      offline.dispose();
    },
  );

  test('legacy examples are removed while user records survive', () async {
    store.saveProduct(
      const Product(
        id: 'real-product',
        name: 'Produk saya',
        category: 'Makanan',
        cost: 1000,
        price: 2000,
        stock: 10,
        minStock: 1,
      ),
    );
    await store.saved;
    final prefs = SharedPreferencesAsync();
    final legacy =
        jsonDecode((await prefs.getString(UmkmStore.storageKey))!)
            as Map<String, dynamic>;
    legacy['version'] = 2;
    legacy['isDemo'] = true;
    await prefs.setString(UmkmStore.storageKey, jsonEncode(legacy));
    final reopened = UmkmStore(clock: () => now);
    await reopened.load();
    expect(reopened.users, isEmpty);
    expect(reopened.products.single.id, 'real-product');
    expect(reopened.sales, isEmpty);
    expect(reopened.expenses, isEmpty);
    expect(reopened.isLoggedIn, isFalse);
    reopened.dispose();
  });

  test(
    'checkout records several products and decrements stock atomically',
    () async {
      final originalCount = store.sales.length;
      final sale = store.checkout({'p1': 2, 'p2': 3}, 'QRIS')!;
      expect(sale.total, 95000);
      expect(sale.costTotal, 57000);
      expect(sale.quantity, 5);
      expect(sale.items.length, 2);
      expect(store.productById('p1')!.stock, 22);
      expect(store.productById('p2')!.stock, 1);
      expect(store.sales.length, originalCount + 1);
      expect(store.lowStock.any((p) => p.id == 'p2'), isTrue);
    },
  );

  test('insufficient or stale stock never partially changes an order', () {
    final originalCount = store.sales.length;
    expect(store.checkout({'p1': 2, 'p2': 5}, 'Tunai'), isNull);
    expect(store.productById('p1')!.stock, 24);
    expect(store.sales.length, originalCount);
    expect(store.checkout({'missing': 1}, 'QRIS'), isNull);
    expect(store.checkout({'p1': 0}, 'QRIS'), isNull);
    expect(store.checkout({}, 'Tunai'), isNull);
    expect(store.checkout({'p1': 1}, 'invalid'), isNull);
    expect(store.checkout({'p1': 1}, 'Transfer'), isNull);
  });

  test(
    'restocking uses current inventory and preserves historical sale prices',
    () {
      final sale = store.checkout({'p1': 1}, 'Tunai')!;
      store.restock('p1', 10);
      store.saveProduct(store.productById('p1')!.copyWith(price: 30000));
      expect(store.productById('p1')!.stock, 33);
      expect(sale.total, 25000);
      store.deleteProduct('p1');
      expect(sale.items.single.name, 'Brownies Cokelat');
      expect(store.sales.contains(sale), isTrue);
    },
  );

  test('period totals exclude earlier dates and future dates', () {
    store.sales.clear();
    store.expenses.clear();
    Sale saleAt(DateTime day) => Sale(
      id: '$day',
      payment: 'Tunai',
      date: day,
      items: const [
        SaleItem(
          productId: 'p1',
          name: 'Produk',
          quantity: 1,
          price: 100000,
          cost: 40000,
        ),
      ],
    );
    store.sales.addAll([
      saleAt(now),
      saleAt(DateTime(2026, 10, 11)),
      saleAt(DateTime(2026, 10, 10)),
      saleAt(DateTime(2026, 9, 30)),
      saleAt(DateTime(2026, 10, 18)),
    ]);
    store.addExpense(
      category: 'Operasional',
      note: 'Biaya',
      amount: 5000,
      date: now,
    );
    expect(store.summary(BusinessPeriod.today).revenue, 100000);
    expect(store.summary(BusinessPeriod.week).revenue, 200000);
    expect(store.summary(BusinessPeriod.month).revenue, 300000);
    expect(store.summary(BusinessPeriod.today).profit, 55000);
  });

  test(
    'serialized saves restore the latest complete state after reopening',
    () async {
      store.setTarget(8000000);
      store.restock('p1', 5);
      final sale = store.checkout({'p1': 2, 'p4': 1}, 'QRIS')!;
      store.addExpense(
        category: 'Transportasi',
        note: 'Kurir',
        amount: 10000,
        date: now,
      );
      await store.saved;
      final reopened = UmkmStore(
        clock: () => now,
        persistence: SharedPreferencesAsync(),
      );
      await reopened.load();
      expect(reopened.loadFailed, isFalse);
      expect(reopened.monthlyTarget, 8000000);
      expect(reopened.productById('p1')!.stock, 27);
      expect(reopened.sales.first.id, sale.id);
      expect(reopened.sales.first.items.length, 2);
      expect(reopened.expenses.first.note, 'Kurir');
      reopened.dispose();
    },
  );

  test('unreadable local data is retained and reported', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString(UmkmStore.storageKey, '{broken');
    await store.load();
    expect(store.loadFailed, isTrue);
    expect(store.storageError, contains('FormatException'));
    expect(await prefs.getString(UmkmStore.storageKey), '{broken');
  });

  test(
    'unreadable connection settings do not block local business data',
    () async {
      store.setTarget(8000000);
      await store.saved;
      final prefs = SharedPreferencesAsync();
      await prefs.setInt(UmkmStore.apiEndpointKey, 42);

      final reopened = UmkmStore(clock: () => now);
      await reopened.load();

      expect(reopened.loadFailed, isFalse);
      expect(reopened.monthlyTarget, 8000000);
      expect(reopened.products, isNotEmpty);
      expect(reopened.storageError, contains('Pengaturan koneksi database'));
      reopened.dispose();
    },
  );

  test(
    'starting an own business clears demo records and survives restart',
    () async {
      const profile = BusinessProfile(
        businessName: 'Kedai Senja',
        ownerName: 'Rani',
        category: 'Minuman',
        address: 'Bandung',
        phone: '081234567890',
      );
      store.startOwnBusiness(profile);
      await store.saved;
      final reopened = UmkmStore(clock: () => now);
      await reopened.load();
      expect(reopened.isDemo, isFalse);
      expect(reopened.profile.businessName, 'Kedai Senja');
      expect(reopened.products, isEmpty);
      expect(reopened.sales, isEmpty);
      expect(reopened.expenses, isEmpty);
      reopened.dispose();
    },
  );

  test('CSV follows selected period and escapes spreadsheet formulas', () {
    store.sales.clear();
    store.sales.add(
      Sale(
        id: 'test',
        payment: 'QRIS',
        date: now,
        items: const [
          SaleItem(
            productId: 'p1',
            name: '=SUM(1,2)',
            quantity: 1,
            price: 10000,
            cost: 5000,
          ),
        ],
      ),
    );
    store.sales.add(
      Sale(
        id: 'older',
        payment: 'Tunai',
        date: now.subtract(const Duration(days: 1)),
        items: const [
          SaleItem(
            productId: 'p2',
            name: 'Kemarin',
            quantity: 1,
            price: 20000,
            cost: 5000,
          ),
        ],
      ),
    );
    final csv = reportCsv(store, BusinessPeriod.today);
    expect(csv, contains("'=SUM(1,2)"));
    expect(csv, isNot(contains('Kemarin')));
    expect(csv, contains('"Omzet","10000"'));
    expect(csv, contains('"Laba bersih","-20000"'));
  });

  test(
    'user login, registration, staff management, and session persistence work',
    () async {
      expect(store.isLoggedIn, isFalse);

      await expectLater(
        () => store.login(identifier: 'dewi', password: 'wrong'),
        throwsFormatException,
      );

      final loggedIn = await store.login(
        identifier: 'dewi',
        password: '123456',
      );
      expect(loggedIn.name, 'Dewi Yulianti');
      expect(store.isLoggedIn, isTrue);

      store.addStaffUser(
        name: 'Budi Santoso',
        username: 'budi',
        password: 'password123',
      );
      expect(store.isOwner, isTrue);
      await store.logout();
      final staff = await store.login(
        identifier: 'budi',
        password: 'password123',
      );
      expect(staff.name, 'Budi Santoso');
      expect(store.isOwner, isFalse);

      await store.saved;
      final reopened = UmkmStore(clock: () => now);
      await reopened.load();
      expect(reopened.isLoggedIn, isTrue);
      expect(reopened.currentUser?.username, 'budi');

      await reopened.logout();
      expect(reopened.isLoggedIn, isFalse);

      final afterLogout = UmkmStore(clock: () => now);
      await afterLogout.load();
      expect(afterLogout.isLoggedIn, isFalse);
      reopened.dispose();
      afterLogout.dispose();
    },
  );

  test('staff user can log in after the owner creates the account', () async {
    store.addStaffUser(
      name: 'Sinta',
      username: 'sinta',
      password: 'rahasia123',
    );
    await store.saved;
    await store.logout();

    final reopened = UmkmStore(clock: () => now);
    await reopened.load();
    final employee = await reopened.login(
      identifier: 'SINTA',
      password: 'rahasia123',
    );

    expect(employee.name, 'Sinta');
    expect(employee.role, 'Kasir');
    expect(reopened.currentUser?.id, employee.id);
    reopened.dispose();
  });

  test('product photo persists across saves and reloads', () async {
    final samplePhoto = base64Encode(utf8.encode('fake-image-bytes'));
    final original = store.productById('p1')!;
    store.saveProduct(original.copyWith(photo: samplePhoto));
    await store.saved;

    final reopened = UmkmStore(clock: () => now);
    await reopened.load();
    expect(reopened.productById('p1')?.photo, samplePhoto);
    reopened.dispose();
  });

  test(
    'scheduled reset archives all history before clearing sales and expenses',
    () async {
      var currentTime = now;
      final resetStore = UmkmStore(
        clock: () => currentTime,
        persistence: SharedPreferencesAsync(),
      );
      seedTestData(resetStore);
      final originalSales = resetStore.sales.length;
      resetStore.addExpense(
        category: 'Operasional',
        note: 'Sewa',
        amount: 10000,
        date: now,
      );
      resetStore.setQrisImage(base64Encode(utf8.encode('qr-image')));
      await resetStore.configureAutoReset(1);
      currentTime = DateTime(2026, 11, 17, 14, 30);

      Uint8List? archive;
      await resetStore.runScheduledAutoReset(() {
        archive = buildReportWorkbookBytes(
          resetStore,
          BusinessPeriod.month,
          includeAllHistory: true,
        );
        return archive!;
      });

      expect(archive, isNotNull);
      expect(archive, isNotEmpty);
      expect(resetStore.sales, isEmpty);
      expect(resetStore.expenses, isEmpty);
      expect(resetStore.products, isNotEmpty);
      expect(resetStore.qrisImage, base64Encode(utf8.encode('qr-image')));
      expect(resetStore.hasAutoResetArchive, isTrue);
      expect(resetStore.lastAutoResetAt, currentTime);
      expect(resetStore.nextAutoResetAt, DateTime(2026, 12, 17, 14, 30));
      expect(originalSales, greaterThan(0));
      await resetStore.saved;

      final reopened = UmkmStore(
        clock: () => currentTime,
        persistence: SharedPreferencesAsync(),
      );
      await reopened.load();
      expect(reopened.sales, isEmpty);
      expect(reopened.expenses, isEmpty);
      expect(reopened.qrisImage, base64Encode(utf8.encode('qr-image')));
      expect(await reopened.readAutoResetArchive(), archive);
      reopened.dispose();
      resetStore.dispose();
    },
  );

  test(
    'spreadsheet workbook builds all integrated sheets with percentages',
    () async {
      await store.login(identifier: 'dewi', password: '123456');
      store.checkout({'p1': 2}, 'QRIS');

      final analytics = BusinessAnalytics.fromStore(
        store,
        BusinessPeriod.month,
      );
      expect(analytics.summary.revenue, greaterThan(0));
      expect(analytics.summary.netMarginPercent, isNonZero);
      expect(
        analytics.payments.fold<double>(0, (s, p) => s + p.percent),
        closeTo(100.0, 0.5),
      );

      final bytes = buildReportWorkbookBytes(store, BusinessPeriod.month);
      expect(bytes, isNotEmpty);

      final workbook = Excel.decodeBytes(bytes);
      expect(
        workbook.tables.keys,
        containsAll([
          'Ringkasan & Persentase',
          'Histori Penjualan',
          'Detail Item',
          'Histori Pengeluaran',
          'Produk & Persentase',
        ]),
      );
      final salesSheet = workbook.tables['Histori Penjualan']!;
      expect(salesSheet.maxRows, greaterThan(1));
      expect(salesSheet.rows[1][10]?.value.toString(), 'Dewi Yulianti');
    },
  );

  test(
    'AI studio content generator respects custom instructions, tone, and options',
    () {
      final product = store.productById('p4')!;
      final generated = generateStudioContent(
        product: product,
        type: 'Caption',
        audience: 'Mahasiswa & anak muda',
        tone: 'Promo Mendesak',
        variant: 1,
        business: 'Kafe Ayem',
        phone: '0812-3456-7890',
        customInstruction: 'Diskon 20% khusus hari Jumat',
        includePrice: true,
        includeCta: true,
        includeHashtags: true,
        hasPhoto: true,
      );
      expect(generated, contains('Kopi Susu Aren'));
      expect(generated, contains('Diskon 20% khusus hari Jumat'));
      expect(generated, contains('Rp18.000'));
      expect(generated, contains('#PromoUMKM'));

      final minimal = generateStudioContent(
        product: null,
        type: 'Story / Reels',
        audience: 'Pelanggan umum',
        tone: 'Santai & Kekinian',
        variant: 0,
        business: 'Kafe Ayem',
        customInstruction: 'Grand opening outlet baru',
        includePrice: false,
        includeCta: false,
        includeHashtags: false,
        hasPhoto: true,
      );
      expect(minimal, contains('Grand opening outlet baru'));
      expect(minimal, isNot(contains('#UMKMIndonesia')));
    },
  );
}
