import 'dart:io';

import 'package:app_flutter/features/auth/data/persistence/login_profile_cache.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_entity.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/load_objectbox_library.dart';

void main() {
  loadObjectBoxLibraryForTests();

  late Directory storeDirectory;
  late Store store;

  setUp(() async {
    storeDirectory = await Directory.systemTemp.createTemp(
      'login_profile_cache',
    );
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);
  });

  tearDown(() async {
    store.close();
    await storeDirectory.delete(recursive: true);
  });

  LoginProfileCache cache({
    String environment = 'test',
    String baseUrl = 'https://api.example.org',
  }) => LoginProfileCache(
    store,
    environment: environment,
    baseUrl: Uri.parse(baseUrl),
  );

  test('save stores exactly the display fields of the account', () {
    final entity = getObjectBoxModel().model.entities.singleWhere(
      (e) => e.name == 'LoginProfileEntity',
    );
    expect(
      entity.properties.map((p) => p.name),
      unorderedEquals(['id', 'scope', 'userId', 'name', 'email']),
    );
    final profile = cache();
    profile.save(
      userId: 'user-1',
      name: 'Test User',
      email: 'tester@example.org',
    );

    final cached = profile.load('user-1');
    expect(cached, isNotNull);
    expect(cached!.userId, 'user-1');
    expect(cached.name, 'Test User');
    expect(cached.email, 'tester@example.org');
    expect(cached.scope, 'login-profile:test:https://api.example.org');
  });

  test('scopes isolate environments, base URLs and trailing slashes', () {
    final production = cache(environment: 'production');
    final staging = cache(environment: 'staging');
    final otherHost = cache(baseUrl: 'https://other.example.org');
    final withSlash = cache(baseUrl: 'https://api.example.org/');

    production.save(userId: 'u1', name: 'P', email: 'p@example.org');
    staging.save(userId: 'u2', name: 'S', email: 's@example.org');
    otherHost.save(userId: 'u3', name: 'O', email: 'o@example.org');
    withSlash.save(userId: 'u4', name: 'W', email: 'w@example.org');

    expect(production.load('u1')!.userId, 'u1');
    expect(staging.load('u2')!.userId, 'u2');
    expect(otherHost.load('u3')!.userId, 'u3');
    // The same endpoint keeps one scope whatever the trailing slash.
    expect(withSlash.load('u4')!.userId, 'u4');
    expect(cache().load('u4')!.userId, 'u4');

    production.clear();
    expect(production.load('u1'), isNull);
    expect(staging.load('u2')!.userId, 'u2');
    expect(otherHost.load('u3')!.userId, 'u3');
    expect(cache().load('u4')!.userId, 'u4');
  });

  test('a new account replaces the previous one', () {
    final profile = cache();
    profile.save(userId: 'old', name: 'Old User', email: 'old@example.org');
    profile.save(userId: 'new', name: 'New User', email: 'new@example.org');

    expect(profile.load('old'), isNull);
    final cached = profile.load('new')!;
    expect(cached.userId, 'new');
    expect(cached.name, 'New User');
    expect(cached.email, 'new@example.org');
    // Exactly one row survives the account switch.
    expect(
      store
          .box<LoginProfileEntity>()
          .query(LoginProfileEntity_.scope.equals(cached.scope))
          .build()
          .find(),
      hasLength(1),
    );
  });

  test('clear erases the cached account and stays idempotent', () {
    final profile = cache();
    profile.save(userId: 'u', name: 'n', email: 'e');
    profile.clear();
    expect(profile.load('u'), isNull);
    profile.clear();
    expect(profile.load('u'), isNull);
  });

  test('load returns null while nothing is cached', () {
    expect(cache().load('u4'), isNull);
  });

  test('the cached row survives a store reopen', () async {
    final profile = cache();
    profile.save(userId: 'u', name: 'n', email: 'e');

    store.close();
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);

    expect(cache().load('u')!.userId, 'u');
  });
}
