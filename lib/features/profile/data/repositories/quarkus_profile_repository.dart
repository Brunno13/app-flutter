import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/profile/data/mappers/profile_response_mapper.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache.dart';
import 'package:app_flutter/features/profile/data/repositories/avatar_multipart.dart';
import 'package:app_flutter/features/profile/data/repositories/profile_call_credentials.dart';
import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/shared/data/network/protected_request.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/network/session_generation.dart';

/// Profile repository backed by the published profile contract of API
/// Quarkus v1.3.0: `/profile/me` and `/profile/me/avatar`.
///
/// The HTTP client stays behind the [HttpTransport] port and the Bearer
/// credential is read per call from [ProfileCallCredentials], wired by the
/// composition root over the auth adapter: the credential never travels
/// through the repository contract and the transport pins it to the same
/// API. Every response is validated strictly, the holder identifier is
/// checked against the session that authorized the call, and transport
/// failures map onto [ProfileFailure]. A 401 spends one serialized renewal
/// of the session contract: reads repeat once with the successor, writes
/// never repeat automatically. Snapshot writes are scoped to
/// the captured generation, so a late response never touches another
/// account's data.
class QuarkusProfileRepository implements ProfileRepository {
  QuarkusProfileRepository(
    this._transport,
    this._auth,
    this._credentials, {
    this.cache,
    this.timeout,
  });

  final HttpTransport _transport;
  final auth.AuthRepository _auth;
  final ProfileCallCredentials _credentials;

  /// Display cache of the confirmed profile and photo; `null` without
  /// ObjectBox. A failed write requires a reload, never a mutation replay.
  final ProfileCache? cache;

  /// Per-request time budget; the transport default applies when null.
  final Duration? timeout;

  // Tracks the latest confirmed avatar metadata per generation in memory so
  // a failed cache.saveProfile never lets downloadAvatar serve stale bytes.
  SessionGeneration? _lastMetadataGeneration;
  AvatarMetadata? _lastConfirmedAvatar;
  bool _profileCacheSyncFailed = false;
  ProfileSnapshot? _memorySnapshot;
  final StreamController<ProfileSnapshot?> _memoryChanges =
      StreamController<ProfileSnapshot?>.broadcast();

  void resetSession() {
    _lastMetadataGeneration = null;
    _lastConfirmedAvatar = null;
    _profileCacheSyncFailed = false;
    _memorySnapshot = null;
    if (cache == null) _memoryChanges.add(null);
  }

  void dispose() => _memoryChanges.close();

  @override
  ProfileSnapshot? readCachedProfile() {
    final userId = _generation()?.userId;
    if (userId == null) {
      return null;
    }
    final store = cache;
    if (store != null) {
      try {
        return store.loadSnapshot(userId);
      } on Object {
        return null;
      }
    }
    final memory = _memorySnapshot;
    return memory != null && memory.profile.id == userId ? memory : null;
  }

  @override
  Stream<ProfileSnapshot?> watchProfile() {
    final userId = _generation()?.userId;
    if (userId == null) {
      return Stream<ProfileSnapshot?>.value(null);
    }
    final store = cache;
    if (store != null) {
      return store.watch(userId);
    }
    return _watchMemory(userId);
  }

  Stream<ProfileSnapshot?> _watchMemory(String userId) async* {
    final forwarder = StreamController<ProfileSnapshot?>();
    final sub = _memoryChanges.stream.listen((snapshot) {
      if (snapshot == null || snapshot.profile.id == userId) {
        forwarder.add(snapshot);
      }
    }, onDone: forwarder.close);
    try {
      forwarder.add(readCachedProfile());
      yield* forwarder.stream;
    } finally {
      await sub.cancel();
      await forwarder.close();
    }
  }

  void _updateMemoryProfile(Profile profile, {Uint8List? avatarBytes}) {
    if (cache != null) return;
    final bytes = profile.avatar == null
        ? null
        : (avatarBytes ??
              (_memorySnapshot?.profile.id == profile.id &&
                      _memorySnapshot?.profile.avatar?.updatedAt ==
                          profile.avatar?.updatedAt &&
                      _memorySnapshot?.profile.avatar?.sizeBytes ==
                          profile.avatar?.sizeBytes
                  ? _memorySnapshot?.avatarBytes
                  : null));
    _memorySnapshot = ProfileSnapshot(profile: profile, avatarBytes: bytes);
    if (!_memoryChanges.isClosed) _memoryChanges.add(_memorySnapshot);
  }

  void _updateMemoryAvatar(String userId, Uint8List? bytes) {
    if (cache != null) return;
    final current = _memorySnapshot;
    if (current == null || current.profile.id != userId) return;
    final nextProfile = bytes == null
        ? Profile(
            id: current.profile.id,
            name: current.profile.name,
            email: current.profile.email,
            avatar: null,
          )
        : current.profile;
    _memorySnapshot = ProfileSnapshot(profile: nextProfile, avatarBytes: bytes);
    if (!_memoryChanges.isClosed) _memoryChanges.add(_memorySnapshot);
  }

  static const String _profilePath = '/profile/me';
  static const String _avatarPath = '/profile/me/avatar';

  /// The PNG signature every stored avatar starts with.
  static const List<int> _pngSignature = [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];

  SessionGeneration? _generation() {
    final session = _auth.currentSession;
    return SessionGeneration.capture(
      session?.user.id,
      session?.sessionId,
      _credentials.userId,
    );
  }

  SessionGeneration _requireGeneration() =>
      _generation() ?? (throw const UnauthorizedFailure());
  bool _ownsGeneration(SessionGeneration generation) =>
      generation.matches(_generation());

  /// Sends a protected request. A 401 spends one serialized renewal of the
  /// session contract; reads repeat once with the successor token, writes
  /// never repeat automatically and surface the failure instead.
  ///
  /// The transport surfaces non-2xx responses as [net.HttpFailure]; the
  /// published contract maps profile errors by status and never exposes an
  /// error body to parse, so the failure status is carried forward in a
  /// synthetic response and the operation-specific mapping stays in the
  /// calling operation.
  Future<HttpResponse> _sendProtected(
    HttpMethod method,
    String path, {
    required SessionGeneration generation,
    String? accept,
    String? contentType,
    String? body,
    List<int>? bodyBytes,
  }) async {
    try {
      return await sendProtected(
        method: method,
        accessToken: () => _credentials.accessToken,
        checkCurrent: () {
          if (!_ownsGeneration(generation)) throw const CancelledFailure();
        },
        renew: _auth.renew,
        send: (token) => _transport.send(
          HttpRequest(
            method: method,
            path: path,
            headers: protectedHeaders(
              token,
              accept: accept,
              contentType: contentType,
            ),
            body: body,
            bodyBytes: bodyBytes,
            timeout: timeout,
          ),
        ),
      );
    } on ManualRetryRequired {
      throw const SessionRenewedRetryFailure();
    } on net.NetworkFailure catch (failure) {
      return _asFailureResponse(failure);
    }
  }

  /// Carries a [net.HttpFailure] status forward; any other transport
  /// failure maps onto a [ProfileFailure] directly.
  HttpResponse _asFailureResponse(net.NetworkFailure failure) {
    if (failure is net.HttpFailure) {
      return HttpResponse(
        statusCode: failure.statusCode,
        headers: const <String, List<String>>{},
        bodyBytes: const <int>[],
      );
    }
    throw _mapTransportFailure(failure);
  }

  ProfileFailure _mapTransportFailure(net.NetworkFailure failure) {
    return switch (failure) {
      net.HttpFailure(statusCode: final code) => _mapStatus(code),
      net.TimeoutFailure() => const TimedOutFailure(),
      net.CancelledFailure() => const CancelledFailure(),
      net.UnavailableFailure() => const ConnectionFailedFailure(),
      net.UnknownFailure() => const UnexpectedResponseFailure(),
    };
  }

  /// Status mapping shared by every operation before the operation-specific
  /// cases (400, 404, 413 and 404-as-absence) are handled by the caller.
  ProfileFailure _mapStatus(int code) {
    return switch (code) {
      401 => const UnauthorizedFailure(),
      409 => const ConflictFailure(),
      503 => const StorageUnavailableFailure(),
      _ when code >= 500 => const ServiceUnavailableFailure(),
      _ => const UnexpectedResponseFailure(),
    };
  }

  @override
  Future<Profile> fetchProfile() async {
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.get,
      _profilePath,
      generation: generation,
    );
    switch (response.statusCode) {
      case 200:
        break;
      case 404:
        throw const AccountMissingFailure();
      default:
        throw _mapStatus(response.statusCode);
    }
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    final profile = _parse(response);
    if (profile.id != generation.userId) throw const CancelledFailure();
    _recordConfirmedMetadata(generation, profile.avatar);
    _cacheProfile(profile);
    _updateMemoryProfile(profile);
    return profile;
  }

  @override
  Future<Profile> updateName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > ProfileRepository.maxNameLength) {
      // The contract validates after trimming; a malformed value must not
      // spend a request.
      throw const InvalidNameFailure();
    }
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.put,
      _profilePath,
      generation: generation,
      contentType: 'application/json',
      body: jsonEncode({'name': trimmed}),
    );
    switch (response.statusCode) {
      case 200:
        break;
      case 400:
        throw const InvalidNameFailure();
      case 404:
        throw const AccountMissingFailure();
      default:
        throw _mapStatus(response.statusCode);
    }
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    final profile = _parse(response);
    if (profile.id != generation.userId) throw const CancelledFailure();
    _recordConfirmedMetadata(generation, profile.avatar);
    _cacheProfile(profile);
    _updateMemoryProfile(profile);
    return profile;
  }

  @override
  Future<Profile> uploadAvatar(Uint8List pngBytes) async {
    if (pngBytes.isEmpty) throw const InvalidImageFailure();
    if (pngBytes.length > ProfileResponseMapper.maxAvatarSizeBytes) {
      throw const ImageTooLargeFailure();
    }
    final generation = _requireGeneration();
    final multipart = buildAvatarMultipart(pngBytes);
    final response = await _sendProtected(
      HttpMethod.put,
      _avatarPath,
      generation: generation,
      contentType: multipart.contentType,
      bodyBytes: multipart.bytes,
    );
    switch (response.statusCode) {
      case 200:
        break;
      case 400:
        throw const InvalidImageFailure();
      case 404:
        throw const AccountMissingFailure();
      case 413:
        throw const ImageTooLargeFailure();
      default:
        throw _mapStatus(response.statusCode);
    }
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    final profile = _parse(response);
    if (profile.id != generation.userId) throw const CancelledFailure();
    final metadata = profile.avatar;
    if (metadata == null) {
      // The server confirmed the write without metadata: keep the display
      // consistent with the confirmed state.
      throw const UnexpectedResponseFailure();
    }
    _recordConfirmedMetadata(generation, metadata);
    _cacheProfile(profile, avatarBytes: pngBytes);
    _updateMemoryProfile(profile, avatarBytes: pngBytes);
    return profile;
  }

  @override
  Future<Uint8List?> downloadAvatar() async {
    final generation = _requireGeneration();
    final hasInMemoryMetadata = generation.matches(_lastMetadataGeneration);
    final cached = _profileCacheSyncFailed
        ? null
        : _loadCachedAvatar(generation.userId);
    final cachedMetadata = hasInMemoryMetadata
        ? _lastConfirmedAvatar
        : _loadCachedProfile(generation.userId)?.avatar;
    if (cached != null &&
        cachedMetadata != null &&
        cached.sizeBytes == cachedMetadata.sizeBytes &&
        // ObjectBox persists DateTime with millisecond precision, whereas the
        // Java API emits nanoseconds (truncated to microseconds by the mapper).
        cached.updatedAt.millisecondsSinceEpoch ==
            cachedMetadata.updatedAt.millisecondsSinceEpoch) {
      return cached.bytes;
    }
    final response = await _sendProtected(
      HttpMethod.get,
      _avatarPath,
      generation: generation,
      accept: 'image/png',
    );
    if (response.statusCode == 404) {
      // The contract treats 404 on the avatar route as absence of photo.
      if (!_ownsGeneration(generation)) throw const CancelledFailure();
      _removeAvatar(generation);
      return null;
    }
    switch (response.statusCode) {
      case 200:
        break;
      default:
        throw _mapStatus(response.statusCode);
    }
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    final bytes = Uint8List.fromList(response.bodyBytes);
    if (bytes.length > ProfileResponseMapper.maxAvatarSizeBytes) {
      throw const UnexpectedResponseFailure();
    }
    if (!_hasPngSignature(bytes)) throw const UnexpectedResponseFailure();
    final contentType = response.header('content-type');
    if (contentType == null || !contentType.startsWith('image/png')) {
      throw const UnexpectedResponseFailure();
    }
    // Key the bytes with the metadata the last confirmed read cached, so
    // the next read reuses them only while the server confirms they are
    // still current.
    if (cachedMetadata != null && !_profileCacheSyncFailed) {
      _cacheAvatar(
        userId: generation.userId,
        bytes: bytes,
        metadata: cachedMetadata,
      );
    }
    _updateMemoryAvatar(generation.userId, bytes);
    return bytes;
  }

  @override
  Future<void> deleteAvatar() async {
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.delete,
      _avatarPath,
      generation: generation,
    );
    switch (response.statusCode) {
      case 204:
        break;
      case 404:
        throw const AccountMissingFailure();
      default:
        throw _mapStatus(response.statusCode);
    }
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    _removeAvatar(generation);
  }

  void _removeAvatar(SessionGeneration generation) {
    _recordConfirmedMetadata(generation, null);
    try {
      cache?.markNoAvatar(generation.userId);
    } on Object {
      _profileCacheSyncFailed = true;
      throw const ProfileSyncFailure();
    }
    _updateMemoryAvatar(generation.userId, null);
  }

  Profile _parse(HttpResponse response) {
    try {
      return ProfileResponseMapper.toProfile(response.bodyUtf8());
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
  }

  static bool _hasPngSignature(List<int> bytes) {
    if (bytes.length < _pngSignature.length) return false;
    for (var index = 0; index < _pngSignature.length; index++) {
      if (bytes[index] != _pngSignature[index]) return false;
    }
    return true;
  }

  void _recordConfirmedMetadata(
    SessionGeneration generation,
    AvatarMetadata? metadata,
  ) {
    _lastMetadataGeneration = generation;
    _lastConfirmedAvatar = metadata;
  }

  void _cacheProfile(Profile profile, {Uint8List? avatarBytes}) {
    try {
      cache?.saveProfile(profile, avatarBytes: avatarBytes);
      _profileCacheSyncFailed = false;
    } on Object {
      _profileCacheSyncFailed = true;
      throw const ProfileSyncFailure();
    }
  }

  void _cacheAvatar({
    required String userId,
    required Uint8List bytes,
    required AvatarMetadata metadata,
  }) {
    try {
      cache?.saveAvatar(userId: userId, bytes: bytes, metadata: metadata);
    } on Object {
      throw const ProfileSyncFailure();
    }
  }

  Profile? _loadCachedProfile(String userId) {
    try {
      return cache?.loadProfile(userId);
    } on Object {
      return null;
    }
  }

  CachedAvatar? _loadCachedAvatar(String userId) {
    try {
      return cache?.loadAvatar(userId);
    } on Object {
      return null;
    }
  }
}
