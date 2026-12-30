import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter/features/profile/data/persistence/avatar_cache_entity.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache_entity.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/persistence/account_scope.dart';

/// Cached avatar bytes with the invalidation key they belong to.
class CachedAvatar {
  const CachedAvatar({
    required this.bytes,
    required this.sizeBytes,
    required this.updatedAt,
  });

  final Uint8List bytes;
  final int sizeBytes;
  final DateTime updatedAt;
}

/// Caches the profile metadata and the avatar bytes of the signed-in
/// holder in ObjectBox.
///
/// Rows are scoped per environment, API base URL and user identifier, and
/// every lookup is keyed by the holder identifier, so reads never cross
/// accounts; the composition root also erases the whole scope on every
/// session boundary, so an account switch leaves no previous data behind.
/// The cache holds display data only: it never authorizes access, its
/// failures are reported as synchronization errors, and secrets never enter it.
/// Operations are synchronous, so no late response can interleave a write.
class ProfileCache {
  ProfileCache(Store store, {required String environment, required Uri baseUrl})
    : this.lazy(() => store, environment: environment, baseUrl: baseUrl);

  ProfileCache.lazy(
    this._open, {
    required String environment,
    required Uri baseUrl,
  }) : _scope = 'profile:${accountScope(environment, baseUrl)}';

  final Store Function() _open;
  Store get _store => _open();
  final String _scope;

  Box<ProfileCacheEntity> get _profileBox => _store.box<ProfileCacheEntity>();
  Box<AvatarCacheEntity> get _avatarBox => _store.box<AvatarCacheEntity>();

  /// Cached profile metadata of [userId], or null when nothing is stored.
  Profile? loadProfile(String userId) {
    final entity = _findProfile(userId);
    if (entity == null) return null;
    return Profile(
      id: entity.userId,
      name: entity.name,
      email: entity.email,
      avatar: entity.hasAvatar
          ? AvatarMetadata(
              contentType: entity.avatarContentType,
              sizeBytes: entity.avatarSizeBytes,
              width: entity.avatarWidth,
              height: entity.avatarHeight,
              updatedAt: entity.avatarUpdatedAt,
            )
          : null,
    );
  }

  /// Stores the confirmed metadata of [userId], replacing any previous row
  /// of the same account.
  void saveProfile(Profile profile, {Uint8List? avatarBytes}) {
    final avatar = profile.avatar;
    _store.runInTransaction(TxMode.write, () {
      if (avatar == null) {
        _removeAvatarScoped(profile.id);
      } else if (avatarBytes != null) {
        saveAvatar(userId: profile.id, bytes: avatarBytes, metadata: avatar);
      }
      _removeProfileScoped(profile.id);
      _profileBox.put(
        ProfileCacheEntity(
          scope: _scope,
          userId: profile.id,
          name: profile.name,
          email: profile.email,
          hasAvatar: avatar != null,
          avatarContentType: avatar?.contentType ?? '',
          avatarSizeBytes: avatar?.sizeBytes ?? 0,
          avatarWidth: avatar?.width ?? 0,
          avatarHeight: avatar?.height ?? 0,
          avatarUpdatedAt: avatar?.updatedAt,
        ),
      );
    });
  }

  /// Cached profile metadata and matching avatar bytes of [userId], or `null`
  /// when no profile metadata is stored yet.
  ProfileSnapshot? loadSnapshot(String userId) {
    final profile = loadProfile(userId);
    if (profile == null) return null;
    final meta = profile.avatar;
    Uint8List? avatarBytes;
    if (meta != null) {
      final cached = loadAvatar(userId);
      if (cached != null &&
          cached.sizeBytes == meta.sizeBytes &&
          cached.updatedAt.millisecondsSinceEpoch ==
              meta.updatedAt.millisecondsSinceEpoch) {
        avatarBytes = cached.bytes;
      }
    }
    return ProfileSnapshot(profile: profile, avatarBytes: avatarBytes);
  }

  /// Observes profile metadata and avatar bytes of [userId] directly from
  /// ObjectBox, emitting the current snapshot immediately and on every write.
  Stream<ProfileSnapshot?> watch(String userId) {
    late StreamController<ProfileSnapshot?> controller;
    StreamSubscription<Object?>? profileSub;
    StreamSubscription<Object?>? avatarSub;

    void emitCurrent() {
      if (controller.isClosed) return;
      try {
        controller.add(loadSnapshot(userId));
      } on Object catch (error, stack) {
        if (!controller.isClosed) controller.addError(error, stack);
      }
    }

    controller = StreamController<ProfileSnapshot?>(
      onListen: () {
        emitCurrent();
        try {
          profileSub = _profileBox
              .query(
                ProfileCacheEntity_.scope.equals(_scope, caseSensitive: true) &
                    ProfileCacheEntity_.userId.equals(
                      userId,
                      caseSensitive: true,
                    ),
              )
              .watch()
              .listen((_) => emitCurrent(), onError: (Object _) {});
          avatarSub = _avatarBox
              .query(
                AvatarCacheEntity_.scope.equals(_scope, caseSensitive: true) &
                    AvatarCacheEntity_.userId.equals(
                      userId,
                      caseSensitive: true,
                    ),
              )
              .watch()
              .listen((_) => emitCurrent(), onError: (Object _) {});
        } on Object {
          // Fail open when ObjectBox is unavailable.
        }
      },
      onCancel: () async {
        await profileSub?.cancel();
        await avatarSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Cached avatar bytes of [userId] with the invalidation key they belong
  /// to, or null when no photo is stored.
  CachedAvatar? loadAvatar(String userId) {
    final entity = _findAvatar(userId);
    if (entity == null || entity.bytes.isEmpty) return null;
    return CachedAvatar(
      bytes: entity.bytes,
      sizeBytes: entity.sizeBytes,
      updatedAt: entity.updatedAt,
    );
  }

  /// Stores the avatar bytes of [userId] keyed by the confirmed metadata,
  /// replacing any previous photo of the same account.
  void saveAvatar({
    required String userId,
    required Uint8List bytes,
    required AvatarMetadata metadata,
  }) {
    _store.runInTransaction(TxMode.write, () {
      _removeAvatarScoped(userId);
      _avatarBox.put(
        AvatarCacheEntity(
          scope: _scope,
          userId: userId,
          bytes: bytes,
          sizeBytes: metadata.sizeBytes,
          updatedAt: metadata.updatedAt,
        ),
      );
    });
  }

  /// Erases the cached avatar bytes of [userId].
  void clearAvatar(String userId) {
    _store.runInTransaction(TxMode.write, () => _removeAvatarScoped(userId));
  }

  /// Marks the cached metadata of [userId] as photo-less while keeping the
  /// confirmed display data, after a confirmed removal.
  void markNoAvatar(String userId) {
    _store.runInTransaction(TxMode.write, () {
      _removeAvatarScoped(userId);
      final entity = _findProfile(userId);
      if (entity == null || !entity.hasAvatar) return;
      entity.hasAvatar = false;
      entity.avatarContentType = '';
      entity.avatarSizeBytes = 0;
      entity.avatarWidth = 0;
      entity.avatarHeight = 0;
      entity.avatarUpdatedAt = DateTime.fromMillisecondsSinceEpoch(0);
      _profileBox.put(entity);
    });
  }

  /// Erases every cached profile and avatar row of this scope.
  void clear() {
    _store.runInTransaction(TxMode.write, () {
      _removeAllScoped(
        _profileBox,
        _profileBox.query(
          ProfileCacheEntity_.scope.equals(_scope, caseSensitive: true),
        ),
      );
      _removeAllScoped(
        _avatarBox,
        _avatarBox.query(
          AvatarCacheEntity_.scope.equals(_scope, caseSensitive: true),
        ),
      );
    });
  }

  ProfileCacheEntity? _findProfile(String userId) {
    final query = _profileBox
        .query(
          ProfileCacheEntity_.scope.equals(_scope, caseSensitive: true) &
              ProfileCacheEntity_.userId.equals(userId, caseSensitive: true),
        )
        .build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }

  AvatarCacheEntity? _findAvatar(String userId) {
    final query = _avatarBox
        .query(
          AvatarCacheEntity_.scope.equals(_scope, caseSensitive: true) &
              AvatarCacheEntity_.userId.equals(userId, caseSensitive: true),
        )
        .build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }

  void _removeProfileScoped(String userId) {
    _removeAllScoped(
      _profileBox,
      _profileBox.query(
        ProfileCacheEntity_.scope.equals(_scope, caseSensitive: true) &
            ProfileCacheEntity_.userId.equals(userId, caseSensitive: true),
      ),
    );
  }

  void _removeAvatarScoped(String userId) {
    _removeAllScoped(
      _avatarBox,
      _avatarBox.query(
        AvatarCacheEntity_.scope.equals(_scope, caseSensitive: true) &
            AvatarCacheEntity_.userId.equals(userId, caseSensitive: true),
      ),
    );
  }

  void _removeAllScoped<T extends Object>(Box<T> box, QueryBuilder<T> query) {
    final built = query.build();
    try {
      for (final id in built.findIds()) {
        box.remove(id);
      }
    } finally {
      built.close();
    }
  }
}
