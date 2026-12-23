import 'dart:io';

import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/security/data/persistence/objectbox_biometric_unlock_preferences.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../../../helpers/auth_api.dart';
import '../../../../helpers/load_objectbox_library.dart';
import '../../../../helpers/memory_secure_storage.dart';

void main() {
  loadObjectBoxLibraryForTests();
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('biometric_prefs_test_');
    addTearDown(() => directory.delete(recursive: true));
  });

  test('isolates deployments and accounts and replaces the previous value', () {
    final store = Store(getObjectBoxModel(), directory: directory.path);
    addTearDown(store.close);
    BiometricUnlockPreferences prefs(String env, String path) =>
        ObjectBoxBiometricUnlockPreferences(
          () => store,
          environment: env,
          baseUrl: Uri.parse('https://example.org/$path'),
        );
    final first = prefs('staging', 'api');
    final second = prefs('production', 'api');
    final third = prefs('staging', 'other');
    first.write('a', true);
    // The trailing slash of the base URL never creates a second scope.
    expect(prefs('staging', 'api/').read('a'), isTrue);
    expect(first.read('b'), isNull);
    expect(second.read('a'), isNull);
    expect(third.read('a'), isNull);
    // A new confirmation replaces the previous value of the account.
    first.write('a', false);
    expect(first.read('a'), isFalse);
    // Clearing one scope never touches the others.
    second.write('a', true);
    first.clear();
    expect(first.read('a'), isNull);
    expect(second.read('a'), isTrue);
    expect(third.read('a'), isNull);
  });

  test('a closed store surfaces the failure to the caller', () {
    final prefs = ObjectBoxBiometricUnlockPreferences(
      () => throw StateError('closed'),
      environment: 'test',
      baseUrl: Uri.parse('https://example.org'),
    );
    expect(() => prefs.read('a'), throwsStateError);
    expect(() => prefs.write('a', true), throwsStateError);
    expect(() => prefs.clear(), throwsStateError);
  });

  test('a new login starts disabled and logout clears the scope', () async {
    final api = await FakeAuthApi.start();
    addTearDown(api.stop);
    final container = GetIt.asNewInstance();
    addTearDown(() => container.reset());
    await configureDependencies(
      container,
      environment: AppEnvironment.staging,
      apiBaseUrl: api.origin,
      objectBoxDirectory: directory.path,
      secureStorage: MemorySecureStorage(),
    );
    final prefs = ObjectBoxBiometricUnlockPreferences(
      () => container<Store>(),
      environment: 'staging',
      baseUrl: Uri.parse(api.origin),
    );
    prefs.write(userIdFixture, true);
    await container<AuthRepository>().login(
      email: 'tester@example.org',
      password: 'fixture',
    );
    // A new login never inherits a stale preference, even for one UUID.
    expect(prefs.read(userIdFixture), isNull);

    prefs.write(userIdFixture, true);
    // The remote revocation fails: the local scope is still erased.
    api.logoutResponse = const ScriptedResponse(503);
    final outcome = await container<AuthRepository>().logout();
    expect(outcome.remote, Revocation.unconfirmed);
    expect(prefs.read(userIdFixture), isNull);
  });
}
