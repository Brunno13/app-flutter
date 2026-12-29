import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/home/data/mappers/home_response_mapper.dart';
import 'package:app_flutter/features/home/data/repositories/home_call_credentials.dart';
import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/features/home/domain/repositories/home_repository.dart';
import 'package:app_flutter/shared/data/network/feature_read_backoff.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;

class _HomeGeneration {
  const _HomeGeneration(this.userId, this.sessionId, this.language);

  final String userId;
  final String? sessionId;
  final String language;

  bool matches(_HomeGeneration other) =>
      userId == other.userId &&
      sessionId == other.sessionId &&
      language == other.language;
}

/// Home summary repository backed by `GET /app/home` and
/// `GET /app/home/{featureId}` (API Quarkus `v1.8.0` / AQK-28).
///
/// Honors `Cache-Control: private, no-store` by keeping at most a strictly
/// session-scoped in-memory snapshot cleared on logout, account change,
/// `401 SESSION_REVOKED`, or explicit invalidation.
class QuarkusHomeRepository implements HomeRepository {
  QuarkusHomeRepository(
    this._transport,
    this._auth,
    this._credentials, {
    this.timeout,
    FeatureReadBackoff? backoff,
    this._resolveAcceptLanguage,
  }) : _backoff = backoff ?? FeatureReadBackoff();

  static const String _homePath = '/app/home';

  final HttpTransport _transport;
  final auth.AuthRepository _auth;
  final HomeCallCredentials _credentials;
  final Duration? timeout;
  final FeatureReadBackoff _backoff;
  final String? Function()? _resolveAcceptLanguage;
  int _cacheRevision = 0;

  _HomeGeneration? _cachedGeneration;
  HomeFeed? _cachedFeed;

  _HomeGeneration _requireGeneration() {
    final session = _auth.currentSession;
    final userId = _credentials.userId;
    if (session == null || userId == null || session.user.id != userId) {
      clearCache();
      throw const HomeUnauthorizedFailure();
    }
    return _HomeGeneration(
      userId,
      session.sessionId,
      effectiveAcceptLanguage(_resolveAcceptLanguage),
    );
  }

  bool _ownsGeneration(_HomeGeneration generation) {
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
    _cachedFeed = null;
  }

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async {
    final generation = _requireGeneration();
    final cached = _cachedFeed;
    final cachedGen = _cachedGeneration;
    if (!forceRefresh &&
        cached != null &&
        cachedGen != null &&
        cachedGen.matches(generation)) {
      return cached;
    }

    final revision = ++_cacheRevision;
    final response = await _sendGetProtected(_homePath, generation, revision);
    _checkRequest(generation, revision);
    if (response.statusCode != 200) {
      throw _mapStatusFailure(response.statusCode);
    }

    final String rawBody;
    try {
      rawBody = response.bodyUtf8();
    } on FormatException {
      throw const HomeUnexpectedFailure();
    }
    final feed = HomeResponseMapper.parseFeed(rawBody);
    _cachedGeneration = generation;
    _cachedFeed = feed;
    return feed;
  }

  @override
  Future<HomeWidget> loadWidget(String featureId) async {
    final generation = _requireGeneration();
    final trimmed = featureId.trim();
    if (!safeFeatureSlugPattern.hasMatch(trimmed)) {
      throw const HomeUnexpectedFailure();
    }
    final path = '$_homePath/${Uri.encodeComponent(trimmed)}';
    final revision = _cacheRevision;
    final response = await _sendGetProtected(path, generation, revision);
    _checkRequest(generation, revision);
    if (response.statusCode != 200) {
      throw _mapStatusFailure(response.statusCode);
    }

    final String rawBody;
    try {
      rawBody = response.bodyUtf8();
    } on FormatException {
      throw const HomeUnexpectedFailure();
    }
    final widget = HomeResponseMapper.parseWidget(rawBody);
    if (widget.featureId != trimmed) throw const HomeUnexpectedFailure();
    final cached = _cachedFeed;
    final cachedGen = _cachedGeneration;
    if (cached != null && cachedGen != null && cachedGen.matches(generation)) {
      _cachedFeed = cached.replaceWidget(widget);
    }
    return widget;
  }

  void _checkRequest(_HomeGeneration generation, int revision) {
    if (!_ownsGeneration(generation)) throw const HomeUnauthorizedFailure();
    if (revision != _cacheRevision ||
        generation.language !=
            effectiveAcceptLanguage(_resolveAcceptLanguage)) {
      throw const HomeCancelledFailure();
    }
  }

  Future<HttpResponse> _sendGetProtected(
    String path,
    _HomeGeneration generation,
    int revision,
  ) async {
    final token = _credentials.accessToken;
    if (token == null) throw const HomeUnauthorizedFailure();
    try {
      return await _request(path, token, generation, revision);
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
          throw const HomeUnauthorizedFailure();
        }
        _checkRequest(generation, revision);
      }
      final nextToken = _credentials.accessToken;
      if (nextToken == null || nextToken == token) {
        clearCache();
        throw const HomeUnauthorizedFailure();
      }
      try {
        return await _request(path, nextToken, generation, revision);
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
    _HomeGeneration generation,
    int revision,
  ) async {
    _checkRequest(generation, revision);
    final remaining = _backoff.remaining(
      generation.userId,
      generation.sessionId,
    );
    if (remaining != null) throw HomeRateLimitedFailure(retryAfter: remaining);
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
          throw const HomeCancelledFailure();
        }
        clearCache();
        throw const HomeUnauthorizedFailure();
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

  HomeFailure _mapNetworkFailure(net.NetworkFailure failure) {
    if (failure is net.TimeoutFailure) return const HomeTimedOutFailure();
    if (failure is net.CancelledFailure) return const HomeCancelledFailure();
    if (failure is net.UnavailableFailure) {
      return const HomeUnavailableFailure();
    }
    if (failure is net.HttpFailure) {
      if (failure.statusCode == 401) return const HomeUnauthorizedFailure();
      if (failure.isFeatureDisabled) return const HomeFeatureDisabledFailure();
      if (failure.isFeatureAccessDenied) {
        return const HomeFeatureAccessDeniedFailure();
      }
      if (failure.statusCode == 404) return const HomeNotFoundFailure();
      if (failure.statusCode == 429) {
        return HomeRateLimitedFailure(retryAfter: failure.retryAfter);
      }
      if (failure.isServerError) return const HomeUnavailableFailure();
      return const HomeUnexpectedFailure();
    }
    return const HomeUnexpectedFailure();
  }

  HomeFailure _mapStatusFailure(int statusCode) {
    if (statusCode == 401) {
      clearCache();
      return const HomeUnauthorizedFailure();
    }
    if (statusCode == 404) return const HomeNotFoundFailure();
    if (statusCode == 429) return const HomeRateLimitedFailure();
    if (statusCode >= 500) return const HomeUnavailableFailure();
    return const HomeUnexpectedFailure();
  }
}
