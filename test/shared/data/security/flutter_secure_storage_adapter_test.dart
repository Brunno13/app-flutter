import 'package:app_flutter/shared/data/security/flutter_secure_storage_adapter.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

import 'dart:async';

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
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakePlatformStorage platform;
  late SecureStorage storage;

  setUp(() {
    platform = _FakePlatformStorage();
    storage = FlutterSecureStorageAdapter(platform);
  });

  group('Android secure storage synchronization', () {
    const channel = MethodChannel('app_flutter/secure_storage');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    setUp(() {
      storage = FlutterSecureStorageAdapter(platform, flushChannel: channel);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    });

    test(
      'waits for persistence after each mutation without sending values',
      () async {
        final pending = Completer<bool>();
        final entered = Completer<void>();
        var calls = 0;
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'flush');
          expect(call.arguments, isNull);
          calls++;
          if (calls == 1) {
            expect(platform.values['key'], 'fixture');
            entered.complete();
            return pending.future;
          }
          expect(platform.values, isEmpty);
          return true;
        });
        var completed = false;
        final write = storage
            .write('key', 'fixture')
            .whenComplete(() => completed = true);
        await entered.future;
        expect(completed, isFalse);
        pending.complete(true);
        await write;
        expect(await storage.read('key'), 'fixture');
        await storage.delete('key');
        expect(calls, 2);
      },
    );

    test(
      'propagates synchronization failures for saves and removals',
      () async {
        messenger.setMockMethodCallHandler(channel, (_) async => false);
        await expectLater(storage.write('key', 'fixture'), throwsStateError);
        await expectLater(storage.delete('key'), throwsStateError);
      },
    );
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
