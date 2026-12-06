import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_account_service.dart';
import 'midtrans_payments.dart';
import 'php_database.dart';
export 'midtrans_payments.dart';

int _storedInt(dynamic value, {int? fallback}) {
  if (value == null && fallback != null) return fallback;
  if (value is int) return value;
  if (value is num && value.isFinite && value == value.roundToDouble()) {
    return value.toInt();
  }
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw const FormatException('Angka dalam data tersimpan tidak valid.');
}

class UserAccount {
  final String id, name, username, role, passwordHash;
  final String? email;
  final DateTime createdAt;

  const UserAccount({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    required this.passwordHash,
    required this.createdAt,
    this.email,
  });

  static String hashPassword(String salt, String password) {
    final digest = sha256.convert(utf8.encode('ruang_usaha:$salt:$password'));
    return '$salt:$digest';
  }

  bool verifyPassword(String password) {
    final parts = passwordHash.split(':');
    if (parts.length != 2) return false;
    return hashPassword(parts[0], password) == passwordHash;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'role': role,
    'passwordHash': passwordHash,
    if (email != null && email!.isNotEmpty) 'email': email,
    'createdAt': createdAt.toIso8601String(),
  };

  Map<String, dynamic> toPublicJson() => {
    'id': id,
    'name': name,
    'username': username,
    'role': role,
    if (email != null && email!.isNotEmpty) 'email': email,
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserAccount.fromJson(Map<String, dynamic> j) => UserAccount(
    id: j['id'] as String,
    name: j['name'] as String,
    username: j['username'] as String,
    role: (j['role'] as String?) ?? 'Pemilik',
    passwordHash: j['passwordHash'] as String? ?? '',
    createdAt:
        DateTime.tryParse((j['createdAt'] as String?) ?? '') ?? DateTime.now(),
    email: j['email'] as String?,
  );
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

bool isValidEmailAddress(String email) => _emailPattern.hasMatch(email.trim());

class BusinessProfile {
  final String businessName, ownerName, category, address, phone;
  const BusinessProfile({
    required this.businessName,
    required this.ownerName,
    required this.category,
    required this.address,
    required this.phone,
  });
  Map<String, dynamic> toJson() => {
    'businessName': businessName,
    'ownerName': ownerName,
    'category': category,
    'address': address,
    'phone': phone,
  };
  factory BusinessProfile.fromJson(Map<String, dynamic> j) => BusinessProfile(
    businessName: j['businessName'],
    ownerName: j['ownerName'],
    category: j['category'],
    address: j['address'],
    phone: j['phone'],
  );
}

class Product {
  final String id, name, category;
  final int cost, price, stock, minStock;
  final String? photo;
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.cost,
    required this.price,
    required this.stock,
    required this.minStock,
    this.photo,
  });
  Product copyWith({
    String? name,
    String? category,
    int? cost,
    int? price,
    int? stock,
    int? minStock,
    String? photo,
    bool clearPhoto = false,
  }) => Product(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    cost: cost ?? this.cost,
    price: price ?? this.price,
    stock: stock ?? this.stock,
    minStock: minStock ?? this.minStock,
    photo: clearPhoto ? null : (photo ?? this.photo),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'cost': cost,
    'price': price,
    'stock': stock,
    'minStock': minStock,
    if (photo != null && photo!.isNotEmpty) 'photo': photo,
  };
  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'],
    name: j['name'],
    category: j['category'],
    cost: _storedInt(j['cost']),
    price: _storedInt(j['price']),
    stock: _storedInt(j['stock']),
    minStock: _storedInt(j['minStock']),
    photo: j['photo'] as String?,
  );
}

class SaleItem {
  final String productId, name;
  final int quantity, price, cost;
  const SaleItem({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
    required this.cost,
  });
  int get total => price * quantity;
  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'quantity': quantity,
    'price': price,
    'cost': cost,
  };
  factory SaleItem.fromJson(Map<String, dynamic> j) => SaleItem(
    productId: j['productId'],
    name: j['name'],
    quantity: _storedInt(j['quantity']),
    price: _storedInt(j['price']),
    cost: _storedInt(j['cost']),
  );
}

class Sale {
  final String id, payment;
  final DateTime date;
  final List<SaleItem> items;
  final String? recordedBy;
  Sale({
    required this.id,
    required this.payment,
    required this.date,
    required List<SaleItem> items,
    this.recordedBy,
  }) : items = List.unmodifiable(items);
  int get total => items.fold(0, (sum, item) => sum + item.total);
  int get costTotal =>
      items.fold(0, (sum, item) => sum + item.cost * item.quantity);
  int get profit => total - costTotal;
  int get quantity => items.fold(0, (sum, item) => sum + item.quantity);
  String get productName => items.map((e) => e.name).join(', ');
  Map<String, dynamic> toJson() => {
    'id': id,
    'payment': payment,
    'date': date.toIso8601String(),
    'items': items.map((e) => e.toJson()).toList(),
    if (recordedBy != null && recordedBy!.isNotEmpty) 'recordedBy': recordedBy,
  };
  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
    id: j['id'],
    payment: j['payment'],
    date: DateTime.parse(j['date']),
    items: (j['items'] as List).map((e) => SaleItem.fromJson(e)).toList(),
    recordedBy: j['recordedBy'] as String?,
  );
}

class Expense {
  final String id, category, note;
  final int amount;
  final DateTime date;
  const Expense({
    required this.id,
    required this.category,
    required this.note,
    required this.amount,
    required this.date,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'note': note,
    'amount': amount,
    'date': date.toIso8601String(),
  };
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
    id: j['id'],
    category: j['category'],
    note: j['note'],
    amount: _storedInt(j['amount']),
    date: DateTime.parse(j['date']),
  );
}

enum BusinessPeriod {
  today('Hari ini'),
  week('7 hari'),
  month('Bulan ini');

  final String label;
  const BusinessPeriod(this.label);
  DateTime start(DateTime now) => switch (this) {
    today => DateTime(now.year, now.month, now.day),
    week => DateTime(now.year, now.month, now.day - 6),
    month => DateTime(now.year, now.month),
  };
  bool includes(DateTime date, DateTime now) =>
      !date.isBefore(start(now)) &&
      date.isBefore(DateTime(now.year, now.month, now.day + 1));
}

class BusinessSummary {
  final List<Sale> sales;
  final List<Expense> expenses;
  BusinessSummary(this.sales, this.expenses);
  int get revenue => sales.fold(0, (s, e) => s + e.total);
  int get costs => sales.fold(0, (s, e) => s + e.costTotal);
  int get spending => expenses.fold(0, (s, e) => s + e.amount);
  int get grossProfit => revenue - costs;
  int get profit => revenue - costs - spending;
  int get units => sales.fold(0, (s, e) => s + e.quantity);

  double get costRatioPercent => revenue == 0 ? 0 : (costs / revenue) * 100;
  double get grossMarginPercent =>
      revenue == 0 ? 0 : (grossProfit / revenue) * 100;
  double get expenseRatioPercent =>
      revenue == 0 ? 0 : (spending / revenue) * 100;
  double get netMarginPercent => revenue == 0 ? 0 : (profit / revenue) * 100;
}

DateTime _addMonths(DateTime date, int months) {
  final monthIndex = date.month - 1 + months;
  final year = date.year + monthIndex ~/ 12;
  final month = monthIndex % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(
    year,
    month,
    date.day.clamp(1, lastDay).toInt(),
    date.hour,
    date.minute,
    date.second,
    date.millisecond,
    date.microsecond,
  );
}

class UmkmStore extends ChangeNotifier {
  static const storageKey = 'ruang_usaha_v1';
  static const recoveryBackupPrefix = 'ruang_usaha_recovery_backup_';
  static const sessionUserKey = 'ruang_usaha_session_user_v1';
  static const apiEndpointKey = 'ruang_usaha_api_endpoint_v1';
  static const apiTokenKey = 'ruang_usaha_api_token_v1';
  static const autoResetArchiveKey = 'ruang_usaha_auto_reset_archive_v1';
  final SharedPreferencesAsync? persistence;
  late final SharedPreferencesAsync _preferences =
      persistence ?? SharedPreferencesAsync();
  final DateTime Function() clock;
  final PhpDatabase _database;
  final bool _ownsDatabase;
  final MidtransPayments _payments;
  final bool _ownsPayments;
  final OwnerCloudService? ownerCloud;
  String apiEndpoint = '';
  String _apiToken = '';
  bool isDemo = false;
  int monthlyTarget = 5000000;
  int autoResetMonths = 0;
  DateTime? nextAutoResetAt;
  DateTime? lastAutoResetAt;
  String? qrisImage;
  bool hasAutoResetArchive = false;
  String? storageError;
  bool loadFailed = false;
  Future<void> _pending = Future.value();
  Future<void> _cloudPending = Future.value();
  String? _cloudUid;
  String? _cloudError;
  bool _disposed = false;
  bool _autoResetRunning = false;
  String? currentUserId;
  BusinessProfile profile = const BusinessProfile(
    businessName: 'Usaha Saya',
    ownerName: '',
    category: 'Makanan & minuman',
    address: '',
    phone: '',
  );
  final List<UserAccount> users = [];
  final List<Product> products = [];
  final List<Sale> sales = [];
  final List<Expense> expenses = [];

  UmkmStore({
    this.persistence,
    DateTime Function()? clock,
    PhpDatabase? database,
    MidtransPayments? payments,
    this.ownerCloud,
  }) : clock = clock ?? DateTime.now,
       _database = database ?? PhpDatabase(),
       _ownsDatabase = database == null,
       _payments = payments ?? MidtransPayments(),
       _ownsPayments = payments == null;

  UserAccount? get currentUser {
    final id = currentUserId;
    if (id == null) return null;
    for (final user in users) {
      if (user.id == id) return user;
    }
    return null;
  }

  bool get isLoggedIn => currentUser != null;
  bool get isOwner => currentUser?.role == 'Pemilik';

  Future<void> load() async {
    late final SharedPreferencesAsync prefs;
    try {
      prefs = _preferences;
      final localSnapshot = await prefs.getString(storageKey);
      if (localSnapshot != null) _restoreSnapshot(localSnapshot);
    } catch (error, stackTrace) {
      debugPrint('Failed to read local business data: $error\n$stackTrace');
      loadFailed = true;
      storageError =
          'Data lokal belum dapat dibaca. Data tidak diubah. Rincian: $error';
      return;
    }

    loadFailed = false;
    final loadWarnings = <String>[];
    try {
      apiEndpoint = await prefs.getString(apiEndpointKey) ?? '';
      _apiToken = await prefs.getString(apiTokenKey) ?? '';
    } catch (error, stackTrace) {
      debugPrint('Failed to read local database settings: $error\n$stackTrace');
      apiEndpoint = '';
      _apiToken = '';
      loadWarnings.add(
        'Pengaturan koneksi database tidak dapat dibaca: $error',
      );
    }

    try {
      final savedSessionUser = await prefs.getString(sessionUserKey);
      currentUserId =
          savedSessionUser != null && users.any((u) => u.id == savedSessionUser)
              ? savedSessionUser
              : null;
    } catch (error, stackTrace) {
      debugPrint('Failed to read local session: $error\n$stackTrace');
      currentUserId = null;
      loadWarnings.add('Sesi login tidak dapat dibaca: $error');
    }

    try {
      hasAutoResetArchive = await prefs.getString(autoResetArchiveKey) != null;
    } catch (error, stackTrace) {
      debugPrint('Failed to read local archive status: $error\n$stackTrace');
      hasAutoResetArchive = false;
      loadWarnings.add('Status arsip lokal tidak dapat dibaca: $error');
    }
    storageError = loadWarnings.isEmpty ? null : loadWarnings.join(' ');

    if (apiEndpoint.isNotEmpty) {
      try {
        final remote = await _database.readSnapshot(
          endpoint: apiEndpoint,
          token: _apiToken,
        );
        if (remote != null) {
          _applySnapshot(remote);
          if (currentUserId != null &&
              !users.any((u) => u.id == currentUserId)) {
            currentUserId = null;
          }
          await _persistSnapshot(jsonEncode(_snapshot()));
        } else {
          await _database.writeSnapshot(
            endpoint: apiEndpoint,
            token: _apiToken,
            snapshot: _snapshot(),
          );
        }
      } catch (error) {
        final remoteError =
            'Database PHP belum dapat dihubungi. Data lokal tetap digunakan. $error';
        storageError = [
          if (storageError != null) storageError!,
          remoteError,
        ].join(' ');
      }
    }

    final owner = currentUser;
    final cloudUid = ownerCloud?.currentUserId;
    if (owner?.role == 'Pemilik' &&
        owner?.email != null &&
        cloudUid != null &&
        ownerCloud?.currentUserEmail == owner!.email!.toLowerCase()) {
      _cloudUid = cloudUid;
      if (apiEndpoint.isEmpty) {
        await _syncCloudForOwner(cloudUid, email: owner.email!, password: null);
      }
    }
  }

  /// Keep the original bytes before replacing unreadable local data.
  /// A failed backup must never overwrite the original snapshot.
  Future<void> recoverLocalData() async {
    if (!loadFailed) return;
    final prefs = persistence ?? SharedPreferencesAsync();
    final raw = await prefs.getString(storageKey);
    if (raw != null) {
      var backupKey = '$recoveryBackupPrefix${clock().microsecondsSinceEpoch}';
      while (await prefs.getString(backupKey) != null) {
        backupKey = '${backupKey}_next';
      }
      await prefs.setString(backupKey, raw);
      if (await prefs.getString(backupKey) != raw) {
        throw const FormatException('Cadangan belum berhasil disimpan.');
      }
    }
    final empty = UmkmStore(clock: clock);
    final snapshot = empty._snapshot();
    empty.dispose();
    // Disconnect sync before starting fresh so the remote copy stays intact.
    await ownerCloud?.signOut();
    _cloudUid = null;
    _cloudError = null;
    await prefs.remove(sessionUserKey);
    await prefs.remove(apiEndpointKey);
    await prefs.remove(apiTokenKey);
    await prefs.setString(storageKey, jsonEncode(snapshot));
    _applySnapshot(snapshot);
    apiEndpoint = '';
    _apiToken = '';
    currentUserId = null;
    loadFailed = false;
    storageError = null;
    notifyListeners();
  }

  Future<void> _persistSession(String? userId) async {
    final prefs = persistence ?? SharedPreferencesAsync();
    if (userId == null) {
      await prefs.remove(sessionUserKey);
    } else {
      await prefs.setString(sessionUserKey, userId);
    }
  }

  Future<UserAccount> login({
    required String identifier,
    required String password,
  }) async {
    final normalized = identifier.trim().toLowerCase();
    if (normalized.isEmpty || password.isEmpty) {
      throw const FormatException('Email/username dan kata sandi wajib diisi.');
    }
    final localUser =
        users
            .where(
              (user) =>
                  user.username.toLowerCase() == normalized ||
                  user.email?.toLowerCase() == normalized,
            )
            .firstOrNull;
    if (localUser != null && localUser.verifyPassword(password)) {
      if (localUser.role == 'Pemilik' &&
          localUser.email != null &&
          ownerCloud != null) {
        try {
          _cloudUid = await ownerCloud!.authenticateLegacyOwner(
            localUser.email!,
            password,
          );
          _setCloudError(null);
          if (apiEndpoint.isEmpty) {
            await _syncCloudForOwner(
              _cloudUid!,
              email: localUser.email!,
              password: password,
            );
          }
        } on OwnerCloudException catch (error) {
          final cachedUid = ownerCloud!.currentUserId;
          _cloudUid =
              error.unavailable &&
                      ownerCloud!.currentUserEmail ==
                          localUser.email!.toLowerCase()
                  ? cachedUid
                  : null;
          _setCloudError(
            'Firebase tidak dapat memvalidasi akun. Login memakai kredensial '
            'lokal; data lokal tetap dapat digunakan. '
            'Periksa Firebase sebelum menyinkronkan. '
            '${error.message}',
          );
        }
      } else {
        _cloudUid = null;
        if (localUser.role != 'Pemilik') await ownerCloud?.signOut();
      }
      currentUserId = localUser.id;
      await _persistSession(localUser.id);
      notifyListeners();
      return currentUser ?? localUser;
    }

    if (localUser == null &&
        ownerCloud != null &&
        isValidEmailAddress(normalized)) {
      final uid = await ownerCloud!.signInOwner(normalized, password);
      _cloudUid = uid;
      if (apiEndpoint.isEmpty) {
        await _syncCloudForOwner(uid, email: normalized, password: password);
      }
      final owner =
          users
              .where(
                (user) =>
                    user.role == 'Pemilik' &&
                    user.email?.toLowerCase() == normalized,
              )
              .firstOrNull;
      if (owner == null) {
        throw StateError(
          'Akun Firebase berhasil masuk, tetapi data pemilik belum tersedia.',
        );
      }
      currentUserId = owner.id;
      await _persistSession(owner.id);
      notifyListeners();
      return owner;
    }
    throw const FormatException('Email/username atau kata sandi tidak sesuai.');
  }

  Future<UserAccount> registerAccount({
    required String name,
    required String email,
    required String username,
    required String password,
    BusinessProfile? initialProfile,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = username.trim().toLowerCase();
    if (users.isNotEmpty) {
      throw const FormatException(
        'Akun awal sudah dibuat. Akun tambahan dapat dibuat oleh Pemilik.',
      );
    }
    if (cleanName.isEmpty) {
      throw const FormatException('Nama lengkap wajib diisi.');
    }
    if (!isValidEmailAddress(cleanEmail)) {
      throw const FormatException('Alamat email pemilik tidak valid.');
    }
    if (cleanUsername.length < 3 || cleanUsername.contains(' ')) {
      throw const FormatException(
        'Username minimal 3 karakter dan tanpa spasi.',
      );
    }
    if (password.length < 6) {
      throw const FormatException('Kata sandi minimal 6 karakter.');
    }
    final duplicateUsername = users.any(
      (user) => user.username.toLowerCase() == cleanUsername,
    );
    if (duplicateUsername) {
      throw const FormatException('Username sudah digunakan.');
    }
    if (ownerCloud != null) {
      try {
        _cloudUid = await ownerCloud!.createOwner(cleanEmail, password);
      } on OwnerCloudException catch (error) {
        if (!error.unavailable) rethrow;
        _cloudUid = null;
        _setCloudError(
          'Firebase sedang tidak tersedia. Akun dibuat di perangkat ini; '
          'masuk kembali saat koneksi tersedia untuk mengaitkan akun. '
          '${error.message}',
        );
      }
    }
    final salt = '${clock().microsecondsSinceEpoch}-${users.length}';
    final user = UserAccount(
      id: newId('USR'),
      name: cleanName,
      username: cleanUsername,
      role: 'Pemilik',
      passwordHash: UserAccount.hashPassword(salt, password),
      createdAt: clock(),
      email: cleanEmail,
    );
    if (initialProfile != null && users.isEmpty) {
      profile = initialProfile;
      products.clear();
      sales.clear();
      expenses.clear();
      isDemo = false;
    }
    users.add(user);
    // Persist the account before its session so an immediate app close cannot
    // leave a session pointing to a user that was never saved.
    await _pending;
    await _persistSnapshot(jsonEncode(_snapshot()));
    await _persistSession(user.id);
    currentUserId = user.id;
    _changed();
    return user;
  }

  Future<void> _syncCloudForOwner(
    String ownerId, {
    required String email,
    required String? password,
  }) async {
    final service = ownerCloud;
    if (service == null || apiEndpoint.isNotEmpty) return;
    try {
      final remote = await service.readBusinessSnapshot(ownerId);
      if (remote == null) {
        _ensureCloudOwner(email, password);
        await _persistSnapshot(jsonEncode(_snapshot()));
        await service.writeBusinessSnapshot(
          ownerId,
          _cloudSnapshot(_snapshot()),
        );
      } else {
        _applyCloudSnapshot(remote, email: email, password: password);
        await _persistSnapshot(jsonEncode(_snapshot()));
        await service.writeBusinessSnapshot(
          ownerId,
          _cloudSnapshot(_snapshot()),
        );
      }
      _setCloudError(null);
    } catch (error) {
      _setCloudError(
        'Firebase belum dapat disinkronkan; data lokal tetap digunakan. '
        '$error',
      );
      if (users.isEmpty) {
        _ensureCloudOwner(email, password);
        await _persistSnapshot(jsonEncode(_snapshot()));
      }
    }
  }

  void _setCloudError(String? error) {
    final previous = _cloudError;
    if (previous != null) {
      storageError =
          storageError
              ?.replaceAll(previous, '')
              .replaceAll(RegExp(r'\s{2,}'), ' ')
              .trim();
      if (storageError?.isEmpty ?? false) storageError = null;
    }
    _cloudError = error;
    if (error != null) {
      storageError = [if (storageError != null) storageError!, error].join(' ');
    }
  }

  void reportFirebaseStartupError(String error) {
    _setCloudError(
      'Firebase tidak dapat dimulai; aplikasi tetap memakai data lokal. '
      '$error',
    );
    notifyListeners();
  }

  void _ensureCloudOwner(String email, String? password) {
    final existingIndex = users.indexWhere(
      (user) =>
          user.role == 'Pemilik' &&
          user.email?.toLowerCase() == email.toLowerCase(),
    );
    final existing = existingIndex < 0 ? null : users[existingIndex];
    final usernameFromEmail = email.split('@').first;
    final username =
        usernameFromEmail.length >= 3 ? usernameFromEmail : 'pemilik';
    final name =
        profile.ownerName.trim().isNotEmpty
            ? profile.ownerName.trim()
            : usernameFromEmail;
    final passwordHash =
        password == null
            ? existing?.passwordHash ?? ''
            : UserAccount.hashPassword(
              '${clock().microsecondsSinceEpoch}-${users.length}',
              password,
            );
    final owner = UserAccount(
      id: existing?.id ?? newId('USR'),
      name: existing?.name ?? name,
      username: existing?.username ?? username,
      role: 'Pemilik',
      passwordHash: passwordHash,
      createdAt: existing?.createdAt ?? clock(),
      email: email.toLowerCase(),
    );
    if (existingIndex < 0) {
      users.add(owner);
    } else {
      users[existingIndex] = owner;
    }
  }

  void _applyCloudSnapshot(
    Map<String, dynamic> remote, {
    required String email,
    required String? password,
  }) {
    final localUsers = List<UserAccount>.of(users);
    final remoteUsers = remote['users'];
    final mergedUsers = <Map<String, dynamic>>[];
    final includedIds = <String>{};
    if (remoteUsers is List) {
      for (final value in remoteUsers) {
        if (value is! Map<String, dynamic>) continue;
        final id = value['id'] as String?;
        final userEmail = value['email'] as String?;
        final username = value['username'] as String?;
        final existing =
            localUsers.where((user) {
              return (id != null && user.id == id) ||
                  (userEmail != null &&
                      user.role == (value['role'] as String? ?? 'Pemilik') &&
                      user.email?.toLowerCase() == userEmail.toLowerCase()) ||
                  (username != null && user.username == username);
            }).firstOrNull;
        mergedUsers.add({
          ...value,
          'passwordHash': existing?.passwordHash ?? '',
        });
        if (id != null) includedIds.add(id);
      }
    }
    for (final user in localUsers) {
      if (!includedIds.contains(user.id)) {
        mergedUsers.add(user.toJson());
      }
    }
    _applySnapshot({...remote, 'users': mergedUsers});
    _ensureCloudOwner(email, password);
  }

  Map<String, dynamic> _cloudSnapshot(Map<String, dynamic> snapshot) => {
    ...snapshot,
    'users':
        (snapshot['users'] as List<dynamic>)
            .map(
              (value) =>
                  UserAccount.fromJson(
                    value as Map<String, dynamic>,
                  ).toPublicJson(),
            )
            .toList(),
  };

  void addStaffUser({
    required String name,
    required String username,
    required String password,
    String role = 'Kasir',
  }) {
    final cleanName = name.trim();
    final cleanUsername = username.trim().toLowerCase();
    if (cleanName.isEmpty) {
      throw const FormatException('Nama pengguna wajib diisi.');
    }
    if (cleanUsername.length < 3 || cleanUsername.contains(' ')) {
      throw const FormatException(
        'Username minimal 3 karakter dan tanpa spasi.',
      );
    }
    if (password.length < 6) {
      throw const FormatException('Kata sandi minimal 6 karakter.');
    }
    if (users.any(
      (u) =>
          u.username.toLowerCase() == cleanUsername ||
          u.email?.toLowerCase() == cleanUsername,
    )) {
      throw const FormatException('Username sudah digunakan.');
    }
    final salt = '${clock().microsecondsSinceEpoch}-${users.length}';
    users.add(
      UserAccount(
        id: newId('USR'),
        name: cleanName,
        username: cleanUsername,
        role: role,
        passwordHash: UserAccount.hashPassword(salt, password),
        createdAt: clock(),
      ),
    );
    _changed();
  }

  bool deleteUser(String userId) {
    if (userId == currentUserId) return false;
    final target = users.where((u) => u.id == userId).firstOrNull;
    if (target == null) return false;
    final ownerCount = users.where((u) => u.role == 'Pemilik').length;
    if (target.role == 'Pemilik' && ownerCount <= 1) return false;
    users.removeWhere((u) => u.id == userId);
    _changed();
    return true;
  }

  Future<void> logout() async {
    final wasOwner = currentUser?.role == 'Pemilik';
    currentUserId = null;
    await _persistSession(null);
    if (wasOwner) {
      await ownerCloud?.signOut();
      _cloudUid = null;
    }
    notifyListeners();
  }

  Future<void> configureRemote({
    required String endpoint,
    required String token,
  }) async {
    final uri = Uri.tryParse(endpoint.trim());
    if (uri == null ||
        !uri.hasScheme ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      throw const FormatException(
        'Alamat API harus berupa URL HTTP atau HTTPS.',
      );
    }
    await _pending;
    apiEndpoint = endpoint.trim();
    if (token.trim().isNotEmpty) _apiToken = token.trim();
    final prefs = persistence ?? SharedPreferencesAsync();
    await prefs.setString(apiEndpointKey, apiEndpoint);
    await prefs.setString(apiTokenKey, _apiToken);
    try {
      final remote = await _database.readSnapshot(
        endpoint: apiEndpoint,
        token: _apiToken,
      );
      if (remote == null) {
        await _database.writeSnapshot(
          endpoint: apiEndpoint,
          token: _apiToken,
          snapshot: _snapshot(),
        );
      } else {
        _applySnapshot(remote);
        if (currentUserId != null && !users.any((u) => u.id == currentUserId)) {
          currentUserId = null;
          await _persistSession(null);
        }
        await _persistSnapshot(jsonEncode(_snapshot()));
      }
      storageError = null;
      notifyListeners();
    } catch (error) {
      storageError = 'Gagal menyambungkan database PHP: $error';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> disconnectRemote() async {
    apiEndpoint = '';
    _apiToken = '';
    final prefs = persistence ?? SharedPreferencesAsync();
    await prefs.remove(apiEndpointKey);
    await prefs.remove(apiTokenKey);
    storageError = null;
    notifyListeners();
  }

  void _requireRemoteEndpoint() {
    if (apiEndpoint.trim().isEmpty) {
      throw const FormatException(
        'Sambungkan database PHP terlebih dahulu di tab Usaha.',
      );
    }
  }

  Future<MidtransOrder> createPayment({
    required List<Map<String, dynamic>> items,
  }) {
    _requireRemoteEndpoint();
    return _payments.create(
      endpoint: apiEndpoint,
      token: _apiToken,
      items: items,
    );
  }

  Future<PaymentRecord> paymentStatus(String orderId) {
    _requireRemoteEndpoint();
    return _payments.status(
      endpoint: apiEndpoint,
      token: _apiToken,
      orderId: orderId,
    );
  }

  Future<List<PaymentRecord>> paymentHistory() {
    _requireRemoteEndpoint();
    return _payments.history(endpoint: apiEndpoint, token: _apiToken);
  }

  Future<void> refreshRemoteSnapshot() async {
    _requireRemoteEndpoint();
    final remote = await _database.readSnapshot(
      endpoint: apiEndpoint,
      token: _apiToken,
    );
    if (remote == null) {
      throw StateError('Data usaha belum tersedia di database PHP.');
    }
    _applySnapshot(remote);
    await _persistSnapshot(jsonEncode(_snapshot()));
    storageError = null;
    notifyListeners();
  }

  bool get isAutoResetDue =>
      autoResetMonths > 0 &&
      nextAutoResetAt != null &&
      !clock().isBefore(nextAutoResetAt!);

  Future<void> configureAutoReset(int months) async {
    if (![0, 1, 3, 6, 12].contains(months)) {
      throw ArgumentError.value(months, 'months', 'Unsupported reset interval');
    }
    autoResetMonths = months;
    nextAutoResetAt = months == 0 ? null : _addMonths(clock(), months);
    _changed();
    await saved;
  }

  Future<Uint8List?> readAutoResetArchive() async {
    final encoded = await (persistence ?? SharedPreferencesAsync()).getString(
      autoResetArchiveKey,
    );
    if (encoded == null) return null;
    return Uint8List.fromList(base64Decode(encoded));
  }

  Future<void> runScheduledAutoReset(Uint8List Function() buildArchive) async {
    if (!isAutoResetDue || _autoResetRunning) return;
    _autoResetRunning = true;
    try {
      final archive = buildArchive();
      if (archive.isEmpty) {
        throw StateError('Spreadsheet arsip kosong.');
      }
      await (persistence ?? SharedPreferencesAsync()).setString(
        autoResetArchiveKey,
        base64Encode(archive),
      );
      hasAutoResetArchive = true;
      lastAutoResetAt = clock();
      nextAutoResetAt = _addMonths(clock(), autoResetMonths);
      sales.clear();
      expenses.clear();
      _changed();
      await saved;
      if (storageError != null) {
        storageError =
            'Arsip spreadsheet tersimpan, tetapi reset belum tersimpan sepenuhnya. '
            '$storageError';
      }
    } catch (error) {
      storageError =
          'Reset otomatis dibatalkan agar data tidak hilang. Arsip gagal disimpan: $error';
    } finally {
      _autoResetRunning = false;
      notifyListeners();
    }
  }

  BusinessSummary summary(BusinessPeriod period) => BusinessSummary(
    sales.where((e) => period.includes(e.date, clock())).toList(),
    expenses.where((e) => period.includes(e.date, clock())).toList(),
  );
  List<Product> get lowStock =>
      products.where((p) => p.stock <= p.minStock).toList();
  Product? productById(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  String newId(String prefix) =>
      '$prefix-${clock().microsecondsSinceEpoch}-${sales.length + expenses.length + products.length + users.length}';
  Future<void> get saved => _pending;
  Map<String, dynamic> _snapshot() => {
    'version': 3,
    'isDemo': isDemo,
    'monthlyTarget': monthlyTarget,
    'autoResetMonths': autoResetMonths,
    'nextAutoResetAt': nextAutoResetAt?.toIso8601String(),
    'lastAutoResetAt': lastAutoResetAt?.toIso8601String(),
    'qrisImage': qrisImage,
    'profile': profile.toJson(),
    'users': users.map((e) => e.toJson()).toList(),
    'products': products.map((e) => e.toJson()).toList(),
    'sales': sales.map((e) => e.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
  };

  void _restoreSnapshot(String raw) =>
      _applySnapshot(jsonDecode(raw) as Map<String, dynamic>);

  void _applySnapshot(Map<String, dynamic> j) {
    final savedProfile = BusinessProfile.fromJson(j['profile']);
    final savedProducts =
        (j['products'] as List).map((e) => Product.fromJson(e)).toList();
    final savedSales =
        (j['sales'] as List).map((e) => Sale.fromJson(e)).toList();
    final savedExpenses =
        (j['expenses'] as List).map((e) => Expense.fromJson(e)).toList();
    final savedUsers =
        j['users'] is List
            ? (j['users'] as List)
                .map((e) => UserAccount.fromJson(e as Map<String, dynamic>))
                .toList()
            : <UserAccount>[];
    final savedTarget = _storedInt(j['monthlyTarget'], fallback: 5000000);
    final savedDemo = switch (j['isDemo']) {
      null || false || 0 || 'false' || '0' => false,
      true || 1 || 'true' || '1' => true,
      _ => throw const FormatException('Status data tidak valid'),
    };
    final savedAutoResetMonths = _storedInt(j['autoResetMonths'], fallback: 0);
    final savedNextAutoResetAt = DateTime.tryParse(
      j['nextAutoResetAt'] as String? ?? '',
    );
    final savedLastAutoResetAt = DateTime.tryParse(
      j['lastAutoResetAt'] as String? ?? '',
    );
    final savedQrisImage = j['qrisImage'] as String?;
    final savedVersion = _storedInt(j['version'], fallback: 1);
    profile = savedProfile;
    users
      ..clear()
      ..addAll(savedUsers);
    products
      ..clear()
      ..addAll(savedProducts);
    sales
      ..clear()
      ..addAll(savedSales);
    expenses
      ..clear()
      ..addAll(savedExpenses);
    monthlyTarget = savedTarget;
    isDemo = savedDemo;
    autoResetMonths = savedAutoResetMonths;
    nextAutoResetAt = savedNextAutoResetAt;
    lastAutoResetAt = savedLastAutoResetAt;
    qrisImage = savedQrisImage;
    // Retire only known legacy examples; keep records entered by the user.
    if (savedVersion < 3) {
      users.removeWhere(
        (u) =>
            u.id == 'u1' && u.username == 'dewi' && u.verifyPassword('123456'),
      );
      if (savedDemo) {
        products.removeWhere((p) => RegExp(r'^p[1-6]$').hasMatch(p.id));
        sales.removeWhere(
          (s) => s.id.startsWith('AY-') && s.recordedBy == 'Dewi Yulianti',
        );
        expenses.removeWhere((e) => const ['e1', 'e2', 'e3'].contains(e.id));
        if (profile.businessName == 'Kafe Ayem') {
          profile = const BusinessProfile(
            businessName: 'Usaha Saya',
            ownerName: '',
            category: 'Makanan & minuman',
            address: '',
            phone: '',
          );
        }
      }
      isDemo = false;
    }
  }

  Future<void> _persistSnapshot(String snapshot) =>
      (persistence ?? SharedPreferencesAsync()).setString(storageKey, snapshot);

  void _changed() {
    // Never replace an unreadable snapshot with partially loaded/empty data.
    if (loadFailed) return;
    notifyListeners();
    // Serialize writes so rapid stock changes cannot overwrite newer snapshots.
    final snapshot = jsonEncode(_snapshot());
    _pending = _pending.then((_) async {
      String? localError;
      try {
        await _persistSnapshot(snapshot);
      } catch (error) {
        localError = 'Gagal menyimpan data lokal: $error';
      }
      String? remoteError;
      if (apiEndpoint.isNotEmpty) {
        try {
          await _database.writeSnapshot(
            endpoint: apiEndpoint,
            token: _apiToken,
            snapshot: jsonDecode(snapshot) as Map<String, dynamic>,
          );
        } catch (error) {
          remoteError = 'Gagal menyimpan ke database PHP: $error';
        }
      }
      if (_cloudUid != null && ownerCloud != null && apiEndpoint.isEmpty) {
        _queueCloudWrite(_cloudUid!, snapshot);
      }
      storageError = [
        if (localError != null) localError,
        if (remoteError != null) remoteError,
        if (_cloudError != null) _cloudError!,
      ].join(' ');
      if (storageError!.isEmpty) storageError = null;
      if (!_disposed) notifyListeners();
    });
  }

  void _queueCloudWrite(String ownerId, String snapshot) {
    final service = ownerCloud;
    if (service == null) return;
    final data = jsonDecode(snapshot) as Map<String, dynamic>;
    final publicData = _cloudSnapshot(data);
    _cloudPending = _cloudPending.then((_) async {
      try {
        await service.writeBusinessSnapshot(ownerId, publicData);
        _setCloudError(null);
      } catch (error) {
        _setCloudError(
          'Gagal menyimpan data ke Firebase. Data lokal tetap tersimpan. '
          '$error',
        );
      }
      if (!_disposed) notifyListeners();
    });
  }

  void retrySave() => _changed();
  void updateProfile(BusinessProfile value) {
    profile = value;
    _changed();
  }

  void setQrisImage(String? value) {
    qrisImage = value;
    _changed();
  }

  void setTarget(int value) {
    if (value <= 0) return;
    monthlyTarget = value;
    _changed();
  }

  void saveProduct(Product product) {
    if (product.price < 1 ||
        product.cost < 0 ||
        product.stock < 0 ||
        product.minStock < 0 ||
        product.name.trim().isEmpty) {
      return;
    }
    final i = products.indexWhere((e) => e.id == product.id);
    if (i < 0) {
      products.add(product);
    } else {
      products[i] = product;
    }
    _changed();
  }

  void deleteProduct(String id) {
    products.removeWhere((e) => e.id == id);
    _changed();
  }

  void restock(String id, int quantity) {
    final product = productById(id);
    if (product == null || quantity < 1) return;
    saveProduct(product.copyWith(stock: product.stock + quantity));
  }

  Sale? checkout(Map<String, int> cart, String payment) {
    if (cart.isEmpty || !['Tunai', 'QRIS'].contains(payment)) {
      return null;
    }
    final items = <SaleItem>[];
    for (final entry in cart.entries) {
      final p = productById(entry.key);
      if (p == null || entry.value < 1 || entry.value > p.stock) return null;
      items.add(
        SaleItem(
          productId: p.id,
          name: p.name,
          quantity: entry.value,
          price: p.price,
          cost: p.cost,
        ),
      );
    }
    // Validate all items before changing inventory or recording the sale.
    for (final entry in cart.entries) {
      final i = products.indexWhere((p) => p.id == entry.key);
      products[i] = products[i].copyWith(
        stock: products[i].stock - entry.value,
      );
    }
    final sale = Sale(
      id: newId('TRX'),
      payment: payment,
      date: clock(),
      recordedBy: currentUser?.name,
      items: items,
    );
    sales.insert(0, sale);
    _changed();
    return sale;
  }

  void addExpense({
    required String category,
    required String note,
    required int amount,
    required DateTime date,
  }) {
    if (amount < 1 || note.trim().isEmpty) return;
    expenses.insert(
      0,
      Expense(
        id: newId('EXP'),
        category: category,
        note: note,
        amount: amount,
        date: date,
      ),
    );
    expenses.sort((a, b) => b.date.compareTo(a.date));
    _changed();
  }

  void startOwnBusiness(BusinessProfile value) {
    profile = value;
    products.clear();
    sales.clear();
    expenses.clear();
    isDemo = false;
    _changed();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsDatabase) _database.close();
    if (_ownsPayments) _payments.close();
    super.dispose();
  }
}
