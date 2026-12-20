import 'dart:io';

import 'package:flutter/services.dart';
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
  FlutterSecureStorageAdapter(this._storage, {MethodChannel? flushChannel})
    : _channel =
          flushChannel ??
          (Platform.isAndroid
              ? const MethodChannel('app_flutter/secure_storage')
              : null);

  final FlutterSecureStorage _storage;

  final MethodChannel? _channel;

  // Do not publish the new pair or send a rotation until Android has
  // completed the plugin's pending SharedPreferences write.
  Future<void> _flush() async {
    if (_channel == null) return;
    if (await _channel.invokeMethod<bool>('flush') != true) {
      throw StateError('Secure storage synchronization failed');
    }
  }

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
    await _flush();
  }

  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
    await _flush();
  }
}
