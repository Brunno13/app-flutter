import 'package:app_flutter/shared/data/security/flutter_secure_storage_adapter.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory stand-in for the platform storage. Host tests never reach the
/// Keychain/Keystore plugin channels, so the fake keeps the suite offline.
class _FakePlatformStorage extends FlutterSecureStorage {
  final values = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}

void main() {
  late _FakePlatformStorage platform;
  late SecureStorage storage;

  setUp(() {
    platform = _FakePlatformStorage();
    storage = FlutterSecureStorageAdapter(platform);
  });

  test('round-trips a secret', () async {
    await storage.write('access_token', '***');
    expect(await storage.read('access_token'), '***');
  });

  test('replaces a previous value', () async {
    await storage.write('access_token', 'first');
    await storage.write('access_token', 'second');
    expect(await storage.read('access_token'), 'second');
  });

  test('returns null for a missing key', () async {
    expect(await storage.read('missing'), isNull);
  });

  test('deletes a stored value and tolerates missing keys', () async {
    await storage.write('refresh_token', 'rotate-me');
    await storage.delete('refresh_token');
    expect(await storage.read('refresh_token'), isNull);

    await storage.delete('never-stored');
    expect(await storage.read('never-stored'), isNull);
  });

  test('keeps keys distinct', () async {
    await storage.write('access_token', 'a');
    await storage.write('refresh_token', 'b');
    expect(await storage.read('access_token'), 'a');
    expect(await storage.read('refresh_token'), 'b');
  });
}
