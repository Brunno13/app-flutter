import 'package:app_flutter/shared/domain/security/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// [SecureStorage] backed by flutter_secure_storage: Keychain on Apple
/// platforms and Keystore-wrapped AES-GCM storage on Android.
///
/// Values pass through untouched and are never logged. The platform storage
/// is injected by the composition root, which owns its security options and
/// the registration of this adapter (tests inject an in-memory stand-in
/// because host tests never reach the platform plugin channels).
class FlutterSecureStorageAdapter implements SecureStorage {
  FlutterSecureStorageAdapter(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
