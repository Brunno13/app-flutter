import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/menu/data/mappers/menu_response_mapper.dart';
import 'package:app_flutter/features/menu/data/repositories/menu_call_credentials.dart';
import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/features/menu/domain/repositories/menu_repository.dart';
import 'package:app_flutter/shared/data/network/feature_read_backoff.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;

class _MenuGeneration {
  const _MenuGeneration(this.userId, this.sessionId, this.language);

  final String userId;
  final String? sessionId;
  final String language;

  bool matches(_MenuGeneration other) =>
      userId == other.userId &&
      sessionId == other.sessionId &&
      language == other.language;
}

/// Menu repository backed by `GET /app/menu` (API Quarkus `v1.8.0` / AQK-28).
///
/// Honors `Cache-Control: private, no-store` by keeping at most a strictly
/// session-scoped in-memory snapshot cleared on logout, account change,
/// `401 SESSION_REVOKED`, or explicit invalidation.
class QuarkusMenuRepository implements MenuRepository {
  QuarkusMenuRepository(
    this._transport,
    this._auth,
    this._credentials, {
    this.timeout,
    FeatureReadBackoff? backoff,
    this._resolveAcceptLanguage,
  }) : _backoff = backoff ?? FeatureReadBackoff();

  static const String _menuPath = '/app/menu';

  final HttpTransport _transport;
  final auth.AuthRepository _auth;
  final MenuCallCredentials _credentials;
  final Duration? timeout;
  final FeatureReadBackoff _backoff;
  final String? Function()? _resolveAcceptLanguage;
  int _cacheRevision = 0;

  _MenuGeneration? _cachedGeneration;
  MenuCatalog? _cachedCatalog;

  _MenuGeneration _requireGeneration() {
    final session = _auth.currentSession;
    final userId = _credentials.userId;
    if (session == null || userId == null || session.user.id != userId) {
      clearCache();
      throw const MenuUnauthorizedFailure();
    }
    return _MenuGeneration(
      userId,
      session.sessionId,
      effectiveAcceptLanguage(_resolveAcceptLanguage),
    );
  }

  bool _ownsGeneration(_MenuGeneration generation) {
    final session = _auth.currentSession;
    return session != null &&
        session.user.id == generation.userId &&
        session.sessionId == generation.sessionId &&
        _credentials.userId == generation.userId;
  }

  Map<String, String> _headers(String token) => <String, String>{
    'Accept': 'application/json',
    'Cache-Control': 'no-store',
    'Pragma': 'no-cache',
    'Authorization': 'Bearer $token',
  };

  @override
  void clearCache() {
    _cacheRevision++;
    _cachedGeneration = null;
    _cachedCatalog = null;
  }

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    final generation = _requireGeneration();
    final cached = _cachedCatalog;
    final cachedGen = _cachedGeneration;
    if (!forceRefresh &&
        cached != null &&
        cachedGen != null &&
        cachedGen.matches(generation)) {
      return cached;
    }

    final revision = ++_cacheRevision;
    final response = await _sendGetProtected(generation, revision);
    _checkRequest(generation, revision);
    if (response.statusCode != 200) {
      throw _mapStatusFailure(response.statusCode);
    }

    final String rawBody;
    try {
      rawBody = response.bodyUtf8();
    } on FormatException {
      throw const MenuUnexpectedFailure();
    }
    final catalog = MenuResponseMapper.parseCatalog(rawBody);
    _cachedGeneration = generation;
    _cachedCatalog = catalog;
    return catalog;
  }

  void _checkRequest(_MenuGeneration generation, int revision) {
    if (!_ownsGeneration(generation)) throw const MenuUnauthorizedFailure();
    if (revision != _cacheRevision ||
        generation.language !=
            effectiveAcceptLanguage(_resolveAcceptLanguage)) {
      throw const MenuCancelledFailure();
    }
  }

  Future<HttpResponse> _sendGetProtected(
    _MenuGeneration generation,
    int revision,
  ) async {
    final token = _credentials.accessToken;
    if (token == null) throw const MenuUnauthorizedFailure();
    try {
      return await _request(_menuPath, token, generation, revision);
    } on net.HttpFailure catch (failure) {
      // The transport handles SESSION_REVOKED for the exact token that sent
      // the request. A previous session must never renew the current one.
      if (failure.statusCode != 401 || failure.isSessionRevoked) {
        throw _mapNetworkFailure(failure);
      }
      _checkRequest(generation, revision);
      if (_credentials.accessToken == token) {
        try {
          await _auth.renew();
        } on Exception {
          _checkRequest(generation, revision);
          clearCache();
          throw const MenuUnauthorizedFailure();
        }
        _checkRequest(generation, revision);
      }
      final nextToken = _credentials.accessToken;
      if (nextToken == null || nextToken == token) {
        clearCache();
        throw const MenuUnauthorizedFailure();
      }
      try {
        return await _request(_menuPath, nextToken, generation, revision);
      } on net.NetworkFailure catch (error) {
        throw _mapNetworkFailure(error);
      }
    } on net.NetworkFailure catch (failure) {
      throw _mapNetworkFailure(failure);
    }
  }

  Future<HttpResponse> _request(
    String path,
    String token,
    _MenuGeneration generation,
    int revision,
  ) async {
    _checkRequest(generation, revision);
    final remaining = _backoff.remaining(
      generation.userId,
      generation.sessionId,
    );
    if (remaining != null) throw MenuRateLimitedFailure(retryAfter: remaining);
    try {
      final response = await _transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: path,
          headers: _headers(token),
          timeout: timeout,
        ),
      );
      _checkRequest(generation, revision);
      return response;
    } on net.HttpFailure catch (failure) {
      if (failure.isSessionRevoked && _ownsGeneration(generation)) {
        if (token != _credentials.accessToken) {
          throw const MenuCancelledFailure();
        }
        clearCache();
        throw const MenuUnauthorizedFailure();
      }
      // A 429 affects the quota for the current session even if its UI
      // request was superseded. Ignore responses from a different session.
      if (failure.statusCode == 429 && _ownsGeneration(generation)) {
        _backoff.defer(
          generation.userId,
          generation.sessionId,
          failure.retryAfter,
        );
      }
      _checkRequest(generation, revision);
      rethrow;
    }
  }

  MenuFailure _mapNetworkFailure(net.NetworkFailure failure) {
    if (failure is net.TimeoutFailure) return const MenuTimedOutFailure();
    if (failure is net.CancelledFailure) return const MenuCancelledFailure();
    if (failure is net.UnavailableFailure) {
      return const MenuUnavailableFailure();
    }
    if (failure is net.HttpFailure) {
      if (failure.statusCode == 401) return const MenuUnauthorizedFailure();
      if (failure.isFeatureDisabled) return const MenuFeatureDisabledFailure();
      if (failure.isFeatureAccessDenied) {
        return const MenuFeatureAccessDeniedFailure();
      }
      if (failure.statusCode == 429) {
        return MenuRateLimitedFailure(retryAfter: failure.retryAfter);
      }
      if (failure.isServerError) return const MenuUnavailableFailure();
      return const MenuUnexpectedFailure();
    }
    return const MenuUnexpectedFailure();
  }

  MenuFailure _mapStatusFailure(int statusCode) {
    if (statusCode == 401) {
      clearCache();
      return const MenuUnauthorizedFailure();
    }
    if (statusCode == 429) return const MenuRateLimitedFailure();
    if (statusCode >= 500) return const MenuUnavailableFailure();
    return const MenuUnexpectedFailure();
  }
}
