import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract interface class OwnerCloudService {
  String? get currentUserId;
  String? get currentUserEmail;

  Future<String> createOwner(String email, String password);
  Future<String> authenticateLegacyOwner(String email, String password);
  Future<String> signInOwner(String email, String password);
  Future<Map<String, dynamic>?> readBusinessSnapshot(String ownerId);
  Future<void> writeBusinessSnapshot(
    String ownerId,
    Map<String, dynamic> snapshot,
  );
  Future<void> signOut();
}

class OwnerCloudException implements Exception {
  final String message;
  final bool unavailable;
  final String? code;

  const OwnerCloudException(
    this.message, {
    this.unavailable = false,
    this.code,
  });

  @override
  String toString() => message;
}

class FirebaseOwnerCloudService implements OwnerCloudService {
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  FirebaseOwnerCloudService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : auth = auth ?? FirebaseAuth.instance,
      firestore = firestore ?? FirebaseFirestore.instance;

  static const _maxChunkRunes = 150000;
  static const _maxChunks = 500;
  static const _networkTimeout = Duration(seconds: 15);

  Future<T> _online<T>(Future<T> operation) => operation.timeout(
    _networkTimeout,
    onTimeout:
        () =>
            throw const OwnerCloudException(
              'Firebase tidak merespons. Data lokal tetap tersedia; coba lagi saat online.',
              unavailable: true,
              code: 'timeout',
            ),
  );

  @override
  String? get currentUserId => auth.currentUser?.uid;

  @override
  String? get currentUserEmail => auth.currentUser?.email?.toLowerCase();

  @override
  Future<String> createOwner(String email, String password) async {
    try {
      final credential = await _online(
        auth.createUserWithEmailAndPassword(email: email, password: password),
      );
      return credential.user!.uid;
    } on FirebaseAuthException catch (error) {
      throw _authError(error);
    }
  }

  @override
  Future<String> authenticateLegacyOwner(String email, String password) async {
    try {
      return await createOwner(email, password);
    } on OwnerCloudException catch (error) {
      if (error.code != 'email-already-in-use') rethrow;
    }
    return signInOwner(email, password);
  }

  @override
  Future<String> signInOwner(String email, String password) async {
    try {
      final credential = await _online(
        auth.signInWithEmailAndPassword(email: email, password: password),
      );
      return credential.user!.uid;
    } on FirebaseAuthException catch (error) {
      throw _authError(error);
    }
  }

  OwnerCloudException _authError(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return const OwnerCloudException(
          'Email sudah terdaftar.',
          code: 'email-already-in-use',
        );
      case 'invalid-email':
        return const OwnerCloudException('Format email tidak valid.');
      case 'weak-password':
        return const OwnerCloudException(
          'Kata sandi Firebase minimal 6 karakter.',
        );
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
        return const OwnerCloudException(
          'Email atau kata sandi Firebase tidak sesuai.',
        );
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return const OwnerCloudException(
          'Aktifkan metode masuk Email/Password di Firebase Authentication.',
          unavailable: true,
          code: 'auth-not-configured',
        );
      case 'network-request-failed':
      case 'timeout':
        return const OwnerCloudException(
          'Firebase tidak dapat dijangkau. Periksa koneksi internet.',
          unavailable: true,
        );
      default:
        return OwnerCloudException(
          'Firebase Authentication gagal (${error.code}): '
          '${error.message ?? 'kesalahan tidak diketahui'}',
        );
    }
  }

  DocumentReference<Map<String, dynamic>> _businessDocument(String ownerId) =>
      firestore.collection('businesses').doc(ownerId);

  @override
  Future<Map<String, dynamic>?> readBusinessSnapshot(String ownerId) =>
      _online(_readBusinessSnapshot(ownerId));

  Future<Map<String, dynamic>?> _readBusinessSnapshot(String ownerId) async {
    try {
      final document = _businessDocument(ownerId);
      // An offline cache miss is not proof that the remote business is empty.
      final metadata = await document.get(
        const GetOptions(source: Source.server),
      );
      if (!metadata.exists) return null;

      final generation = metadata.data()?['generation'] as String?;
      final chunkCount = metadata.data()?['chunkCount'] as int?;
      if (generation == null || chunkCount == null || chunkCount < 1) {
        throw StateError('Metadata snapshot Firebase tidak valid.');
      }
      if (chunkCount > _maxChunks) {
        throw StateError('Jumlah bagian snapshot Firebase melebihi batas.');
      }

      final chunks = document.collection('snapshotChunks');
      final contents = <String>[];
      for (var index = 0; index < chunkCount; index++) {
        final chunk = await chunks
            .doc('$generation-$index')
            .get(const GetOptions(source: Source.server));
        final content = chunk.data()?['content'];
        if (!chunk.exists || content is! String) {
          throw StateError('Snapshot Firebase tidak lengkap.');
        }
        contents.add(content);
      }

      final decoded = jsonDecode(contents.join());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format snapshot Firebase tidak valid.');
      }
      return decoded;
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
  }

  @override
  Future<void> writeBusinessSnapshot(
    String ownerId,
    Map<String, dynamic> snapshot,
  ) async {
    try {
      final document = _businessDocument(ownerId);
      final chunks = document.collection('snapshotChunks');
      final previousMetadata = await _online(
        document.get(const GetOptions(source: Source.server)),
      );
      final previousGeneration =
          previousMetadata.data()?['generation'] as String?;
      final content = jsonEncode(snapshot);
      final parts = _splitIntoChunks(content);
      if (parts.length > _maxChunks) {
        throw StateError(
          'Data terlalu besar untuk disinkronkan ke Firebase. '
          'Data lokal tetap tersimpan.',
        );
      }

      final generation = DateTime.now().microsecondsSinceEpoch.toString();
      for (var index = 0; index < parts.length; index++) {
        await _online(
          chunks.doc('$generation-$index').set({
            'generation': generation,
            'index': index,
            'content': parts[index],
          }),
        );
      }
      await _online(
        document.set({
          'formatVersion': 1,
          'generation': generation,
          'chunkCount': parts.length,
          'updatedAt': FieldValue.serverTimestamp(),
        }),
      );

      if (previousGeneration != null && previousGeneration != generation) {
        final previousChunks = await _online(
          chunks
              .where('generation', isEqualTo: previousGeneration)
              .get(const GetOptions(source: Source.server)),
        );
        for (var start = 0; start < previousChunks.docs.length; start += 450) {
          final batch = firestore.batch();
          for (final stale in previousChunks.docs.skip(start).take(450)) {
            batch.delete(stale.reference);
          }
          await _online(batch.commit());
        }
      }
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
  }

  List<String> _splitIntoChunks(String value) {
    final chunks = <String>[];
    var buffer = StringBuffer();
    var runeCount = 0;
    for (final rune in value.runes) {
      buffer.writeCharCode(rune);
      runeCount++;
      if (runeCount == _maxChunkRunes) {
        chunks.add(buffer.toString());
        buffer = StringBuffer();
        runeCount = 0;
      }
    }
    if (runeCount > 0) chunks.add(buffer.toString());
    return chunks;
  }

  OwnerCloudException _firestoreError(FirebaseException error) {
    final unavailable = const {
      'unavailable',
      'deadline-exceeded',
      'cancelled',
    }.contains(error.code);
    return OwnerCloudException(
      'Firestore gagal (${error.code}): '
      '${error.message ?? 'kesalahan tidak diketahui'}',
      unavailable: unavailable,
    );
  }

  @override
  Future<void> signOut() => auth.signOut();
}
