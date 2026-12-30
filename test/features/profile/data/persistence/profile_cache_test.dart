import 'dart:io';
import 'dart:typed_data';

import 'package:app_flutter/features/profile/data/persistence/avatar_cache_entity.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache_entity.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/load_objectbox_library.dart';

final _avatarMetadata = AvatarMetadata(
  contentType: 'image/png',
  sizeBytes: 11,
  width: 512,
  height: 512,
  updatedAt: DateTime.utc(2026, 12, 21, 22, 0, 0, 123),
);

Profile _profile({
  String id = 'user-1',
  String name = 'Test User',
  String email = 'tester@example.org',
  AvatarMetadata? avatar,
}) => Profile(id: id, name: name, email: email, avatar: avatar);

final _avatarBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);

void main() {
  loadObjectBoxLibraryForTests();

  late Directory storeDirectory;
  late Store store;

  setUp(() async {
    storeDirectory = await Directory.systemTemp.createTemp('profile_cache');
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);
  });

  tearDown(() async {
    store.close();
    await storeDirectory.delete(recursive: true);
  });

  ProfileCache cache({
    String environment = 'test',
    String baseUrl = 'https://api.example.org',
  }) => ProfileCache(
    store,
    environment: environment,
    baseUrl: Uri.parse(baseUrl),
  );

  test('stores the cached metadata under the documented scope', () {
    final entity = getObjectBoxModel().model.entities.singleWhere(
      (e) => e.name == 'ProfileCacheEntity',
    );
    expect(
      entity.properties.map((p) => p.name),
      unorderedEquals([
        'id',
        'scope',
        'userId',
        'name',
        'email',
        'hasAvatar',
        'avatarContentType',
        'avatarSizeBytes',
        'avatarWidth',
        'avatarHeight',
        'avatarUpdatedAt',
      ]),
    );

    final profile = cache();
    profile.saveProfile(_profile(avatar: _avatarMetadata));

    final cached = profile.loadProfile('user-1');
    expect(cached, isNotNull);
    expect(cached!.id, 'user-1');
    expect(cached.name, 'Test User');
    expect(cached.email, 'tester@example.org');
    expect(cached.avatar, isNotNull);
    expect(cached.avatar!.sizeBytes, 11);
    expect(cached.avatar!.updatedAt, _avatarMetadata.updatedAt);
    final query = store
        .box<ProfileCacheEntity>()
        .query(ProfileCacheEntity_.userId.equals('user-1'))
        .build();
    try {
      final row = query.findFirst()!;
      expect(row.scope, 'profile:test:https://api.example.org');
    } finally {
      query.close();
    }
  });

  test('round-trips the avatar bytes with their invalidation key', () {
    final profile = cache();
    profile.saveAvatar(
      userId: 'user-1',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );

    final cached = profile.loadAvatar('user-1');
    expect(cached, isNotNull);
    expect(cached!.bytes, _avatarBytes);
    expect(cached.sizeBytes, 11);
    expect(cached.updatedAt, _avatarMetadata.updatedAt);
  });

  test('replacing the avatar keeps a single stored photo', () {
    final profile = cache();
    profile.saveAvatar(
      userId: 'user-1',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );
    final replacement = AvatarMetadata(
      contentType: 'image/png',
      sizeBytes: 12,
      width: 256,
      height: 256,
      updatedAt: DateTime.utc(2026, 12, 22),
    );
    profile.saveAvatar(
      userId: 'user-1',
      bytes: Uint8List.fromList(List.filled(12, 7)),
      metadata: replacement,
    );

    final cached = profile.loadAvatar('user-1')!;
    expect(cached.sizeBytes, 12);
    expect(cached.updatedAt, replacement.updatedAt);
    final query = store
        .box<AvatarCacheEntity>()
        .query(AvatarCacheEntity_.userId.equals('user-1'))
        .build();
    try {
      expect(query.find(), hasLength(1));
    } finally {
      query.close();
    }
  });

  test('avatar and metadata are committed and removed together', () {
    final profile = cache();
    profile.saveProfile(
      _profile(avatar: _avatarMetadata),
      avatarBytes: _avatarBytes,
    );
    expect(profile.loadSnapshot('user-1')!.avatarBytes, _avatarBytes);
    profile.markNoAvatar('user-1');
    expect(profile.loadAvatar('user-1'), isNull);
    expect(profile.loadSnapshot('user-1')!.profile.avatar, isNull);
  });

  test('clearAvatar erases only the bytes', () {
    final profile = cache();
    profile.saveProfile(_profile(avatar: _avatarMetadata));
    profile.saveAvatar(
      userId: 'user-1',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );

    profile.clearAvatar('user-1');

    expect(profile.loadAvatar('user-1'), isNull);
    expect(profile.loadProfile('user-1')!.avatar, isNotNull);
  });

  test('markNoAvatar keeps the display data and drops the photo', () {
    final profile = cache();
    profile.saveProfile(_profile(avatar: _avatarMetadata));

    profile.markNoAvatar('user-1');

    final cached = profile.loadProfile('user-1')!;
    expect(cached.avatar, isNull);
    expect(cached.name, 'Test User');
    expect(cached.email, 'tester@example.org');
  });

  test('markNoAvatar is a no-op without a cached profile', () {
    final profile = cache();
    profile.saveProfile(_profile());
    profile.markNoAvatar('user-1');
    expect(profile.loadProfile('user-1')!.avatar, isNull);
    profile.markNoAvatar('missing');
    expect(profile.loadProfile('user-1')!.name, 'Test User');
  });

  test('scopes isolate environments, base URLs and accounts', () {
    final production = cache(environment: 'production');
    final staging = cache(environment: 'staging');
    final otherHost = cache(baseUrl: 'https://other.example.org');
    final withSlash = cache(baseUrl: 'https://api.example.org/');

    production.saveProfile(_profile(id: 'u1'));
    staging.saveProfile(_profile(id: 'u2'));
    otherHost.saveProfile(_profile(id: 'u3'));
    withSlash.saveProfile(_profile(id: 'u4'));
    production.saveAvatar(
      userId: 'u1',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );

    expect(production.loadProfile('u1')!.id, 'u1');
    expect(staging.loadProfile('u2')!.id, 'u2');
    expect(otherHost.loadProfile('u3')!.id, 'u3');
    // The same endpoint keeps one scope whatever the trailing slash.
    expect(withSlash.loadProfile('u4')!.id, 'u4');
    expect(cache().loadProfile('u4')!.id, 'u4');
    // Another account of the same scope never sees the photo.
    expect(production.loadAvatar('u2'), isNull);
    expect(production.loadAvatar('u1'), isNotNull);

    production.clear();
    expect(production.loadProfile('u1'), isNull);
    expect(production.loadAvatar('u1'), isNull);
    expect(staging.loadProfile('u2')!.id, 'u2');
    expect(otherHost.loadProfile('u3')!.id, 'u3');
    expect(cache().loadProfile('u4')!.id, 'u4');
  });

  test('rows never cross accounts and the boundary clear erases them', () {
    final profile = cache();
    profile.saveProfile(_profile(id: 'old', name: 'Old User'));
    profile.saveAvatar(
      userId: 'old',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );
    profile.saveProfile(_profile(id: 'new', name: 'New User'));

    // The new account sees nothing of the previous one.
    expect(profile.loadProfile('new')!.name, 'New User');
    expect(profile.loadProfile('new')!.avatar, isNull);
    expect(profile.loadAvatar('new'), isNull);
    // The session boundary erases the previous account entirely.
    profile.clear();
    expect(profile.loadProfile('old'), isNull);
    expect(profile.loadAvatar('old'), isNull);
  });

  test('clear is idempotent', () {
    final profile = cache();
    profile.saveProfile(_profile());
    profile.saveAvatar(
      userId: 'user-1',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );
    profile.clear();
    profile.clear();
    expect(profile.loadProfile('user-1'), isNull);
    expect(profile.loadAvatar('user-1'), isNull);
  });

  test('cached rows survive a store reopen', () {
    final profile = cache();
    profile.saveProfile(_profile(avatar: _avatarMetadata));
    profile.saveAvatar(
      userId: 'user-1',
      bytes: _avatarBytes,
      metadata: _avatarMetadata,
    );

    store.close();
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);

    expect(cache().loadProfile('user-1')!.avatar, isNotNull);
    expect(cache().loadAvatar('user-1')!.bytes, _avatarBytes);
  });
}
