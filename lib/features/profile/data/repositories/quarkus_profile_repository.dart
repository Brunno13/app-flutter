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
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;

/// The session generation an operation started under: the holder identity
/// and the server-side session that authorized it. A late response that no
/// longer matches is discarded instead of applied.
typedef _Generation = ({String userId, String? sessionId});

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
/// never repeat automatically. Cache writes are best-effort and scoped to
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
  /// ObjectBox. Optional by design: the cache never authorizes access and
  /// never blocks a confirmed operation.
  final ProfileCache? cache;

  /// Per-request time budget; the transport default applies when null.
  final Duration? timeout;

  // Tracks the latest confirmed avatar metadata per generation in memory so
  // a failed cache.saveProfile never lets downloadAvatar serve stale bytes.
  _Generation? _lastMetadataGeneration;
  AvatarMetadata? _lastConfirmedAvatar;
  bool _profileCacheSyncFailed = false;

  static const String _profilePath = '/profile/me';
  static const String _avatarPath = '/profile/me/avatar';

  /// The authorization scheme of the published contract.
  static const String _tokenScheme = 'Bearer';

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

  /// Headers of a protected operation: the no-store policy of the profile
  /// routes plus the Bearer credential of the current session.
  static Map<String, String> _headersFor(
    String accessToken, {
    String? accept,
    String? contentType,
  }) {
    final headers = <String, String>{
      'Accept': accept ?? 'application/json',
      'Cache-Control': 'no-store',
      'Pragma': 'no-cache',
      'Authorization': '$_tokenScheme $accessToken',
    };
    if (contentType != null) headers['Content-Type'] = contentType;
    return headers;
  }

  _Generation _requireGeneration() {
    final session = _auth.currentSession;
    final userId = _credentials.userId;
    if (session == null || userId == null || session.user.id != userId) {
      throw const UnauthorizedFailure();
    }
    return (userId: userId, sessionId: session.sessionId);
  }

  bool _ownsGeneration(_Generation generation) {
    final session = _auth.currentSession;
    return session != null &&
        session.user.id == generation.userId &&
        session.sessionId == generation.sessionId &&
        _credentials.userId == generation.userId;
  }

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
    required _Generation generation,
    required bool retryOnRenewal,
    String? accept,
    String? contentType,
    String? body,
    List<int>? bodyBytes,
  }) async {
    var token = _credentials.accessToken;
    if (token == null) throw const UnauthorizedFailure();
    HttpResponse response;
    try {
      response = await _transport.send(
        HttpRequest(
          method: method,
          path: path,
          headers: _headersFor(token, accept: accept, contentType: contentType),
          body: body,
          bodyBytes: bodyBytes,
          timeout: timeout,
        ),
      );
    } on net.NetworkFailure catch (failure) {
      if (failure is net.HttpFailure && failure.isSessionRevoked) {
        throw const UnauthorizedFailure();
      }
      response = _asFailureResponse(failure);
    }
    if (response.statusCode != 401) return response;
    if (!_ownsGeneration(generation)) throw const UnauthorizedFailure();

    auth.AuthSession? renewed;
    try {
      renewed = await _auth.renew();
    } on Object {
      renewed = null;
    }
    if (renewed == null || !_ownsGeneration(generation)) {
      throw const UnauthorizedFailure();
    }
    token = _credentials.accessToken;
    if (token == null) {
      throw const UnauthorizedFailure();
    }
    if (!retryOnRenewal) {
      throw const SessionRenewedRetryFailure();
    }
    try {
      response = await _transport.send(
        HttpRequest(
          method: method,
          path: path,
          headers: _headersFor(token, accept: accept, contentType: contentType),
          body: body,
          bodyBytes: bodyBytes,
          timeout: timeout,
        ),
      );
    } on net.NetworkFailure catch (failure) {
      if (failure is net.HttpFailure && failure.isSessionRevoked) {
        throw const UnauthorizedFailure();
      }
      response = _asFailureResponse(failure);
    }
    return response;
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
      retryOnRenewal: true,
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
    final profileSaved = _cacheProfile(profile);
    if (!profileSaved) _clearCachedAvatar(generation.userId);
    if (profile.avatar == null) _clearCachedAvatar(generation.userId);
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
      retryOnRenewal: false,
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
    if (!_cacheProfile(profile)) _clearCachedAvatar(generation.userId);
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
      retryOnRenewal: false,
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
    if (!_cacheProfile(profile)) _clearCachedAvatar(generation.userId);
    _cacheAvatar(
      userId: generation.userId,
      bytes: pngBytes,
      metadata: metadata,
    );
    return profile;
  }

  @override
  Future<Uint8List?> downloadAvatar() async {
    final generation = _requireGeneration();
    final hasInMemoryMetadata = _lastMetadataGeneration == generation;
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
      retryOnRenewal: true,
      accept: 'image/png',
    );
    if (response.statusCode == 404) {
      // The contract treats 404 on the avatar route as absence of photo.
      if (_ownsGeneration(generation)) _clearCachedAvatar(generation.userId);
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
    return bytes;
  }

  @override
  Future<void> deleteAvatar() async {
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.delete,
      _avatarPath,
      generation: generation,
      retryOnRenewal: false,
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
    // The removal is confirmed: erase the cached photo immediately.
    _recordConfirmedMetadata(generation, null);
    _clearCachedAvatar(generation.userId);
    _markNoAvatar(generation.userId);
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
    _Generation generation,
    AvatarMetadata? metadata,
  ) {
    _lastMetadataGeneration = generation;
    _lastConfirmedAvatar = metadata;
  }

  // Display cache only: a storage failure never blocks a confirmed
  // operation. Returns whether the cache write succeeded.
  bool _cacheProfile(Profile profile) {
    try {
      cache?.saveProfile(profile);
      _profileCacheSyncFailed = false;
      return true;
    } on Object {
      _profileCacheSyncFailed = true;
      return false;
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
      // Fail open.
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

  void _clearCachedAvatar(String userId) {
    try {
      cache?.clearAvatar(userId);
    } on Object {
      // Fail open.
    }
  }

  void _markNoAvatar(String userId) {
    try {
      cache?.markNoAvatar(userId);
    } on Object {
      // Fail open.
    }
  }
}
