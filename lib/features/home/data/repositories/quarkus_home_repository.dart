import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/home/data/mappers/home_response_mapper.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache.dart';
import 'package:app_flutter/features/home/data/repositories/home_call_credentials.dart';
import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/features/home/domain/repositories/home_repository.dart';
import 'package:app_flutter/shared/data/network/feature_read_backoff.dart';
import 'package:app_flutter/shared/data/network/protected_request.dart';
import 'package:app_flutter/shared/data/persistence/catalog_snapshots.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/network/session_generation.dart';

/// Synchronizes a localized, account-scoped display snapshot.
class QuarkusHomeRepository implements HomeRepository {
  QuarkusHomeRepository(
    this._transport,
    this._auth,
    this._credentials, {
    this.timeout,
    FeatureReadBackoff? backoff,
    this._resolveAcceptLanguage,
    HomeFeedCache? cache,
    this._invalidateRelated,
  }) : _snapshots = CatalogSnapshots<HomeFeed>(cache),
       _backoff = backoff ?? FeatureReadBackoff();

  static const String _homePath = '/app/home';

  final HttpTransport _transport;
  final auth.AuthRepository _auth;
  final HomeCallCredentials _credentials;
  final Duration? timeout;
  final FeatureReadBackoff _backoff;
  final String? Function()? _resolveAcceptLanguage;
  final CatalogSnapshots<HomeFeed> _snapshots;
  final void Function()? _invalidateRelated;

  SessionGeneration? _generation() {
    final session = _auth.currentSession;
    return SessionGeneration.capture(
      session?.user.id,
      session?.sessionId,
      _credentials.userId,
    );
  }

  CatalogScope? _activeScope() {
    final generation = _generation();
    return generation == null
        ? null
        : CatalogScope(
            generation,
            effectiveAcceptLanguage(_resolveAcceptLanguage),
          );
  }

  @override
  HomeFeed? readCachedHome() {
    final scope = _activeScope();
    return scope == null ? null : _snapshots.read(scope);
  }

  @override
  Stream<HomeFeed?> watchHome() {
    final scope = _activeScope();
    if (scope == null) return Stream.value(null);
    return _snapshots
        .watch(scope)
        .map((value) => scope.matches(_activeScope()) ? value : null);
  }

  CatalogScope _requireGeneration() =>
      _activeScope() ?? (throw const HomeUnauthorizedFailure());

  bool _ownsGeneration(CatalogScope scope) =>
      scope.generation.matches(_generation());

  @override
  void cancelPending() => _snapshots.revision++;

  void clearLocal() => _snapshots.clear(_credentials.userId);

  void clearSession() => _snapshots.clear();

  @override
  void clearCache() {
    try {
      clearLocal();
    } finally {
      _invalidateRelated?.call();
    }
  }

  void dispose() => _snapshots.dispose();

  HomeFeed _persist(CatalogScope scope, HomeFeed snapshot) {
    try {
      return _snapshots.write(scope, snapshot);
    } on Object {
      throw const HomeUnexpectedFailure();
    }
  }

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async {
    final generation = _requireGeneration();
    if (!forceRefresh) {
      final cached = _snapshots.read(generation);
      if (cached != null) return cached;
    }

    final revision = ++_snapshots.revision;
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
    return _persist(generation, feed);
  }

  @override
  Future<HomeWidget> loadWidget(String featureId) async {
    final generation = _requireGeneration();
    final trimmed = featureId.trim();
    if (!safeFeatureSlugPattern.hasMatch(trimmed)) {
      throw const HomeUnexpectedFailure();
    }
    final path = '$_homePath/${Uri.encodeComponent(trimmed)}';
    final revision = _snapshots.revision;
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
    final cached = _snapshots.read(generation);
    if (cached == null ||
        !cached.widgets.any((item) => item.featureId == trimmed)) {
      return widget;
    }
    final persisted = _persist(generation, cached.replaceWidget(widget));
    return persisted.widgets.firstWhere((item) => item.featureId == trimmed);
  }

  void _removeDeniedWidget(CatalogScope scope, String featureId) {
    final remaining = _snapshots.read(scope)?.removeWidget(featureId);
    // Drop the revoked item across all translations. Keep allowed siblings
    // for the visible locale even if the next network request fails.
    clearCache();
    if (remaining != null && remaining.widgets.isNotEmpty) {
      _persist(scope, remaining);
    }
  }

  void _checkRequest(CatalogScope generation, int revision) {
    if (!_ownsGeneration(generation)) throw const HomeUnauthorizedFailure();
    if (revision != _snapshots.revision ||
        generation.language !=
            effectiveAcceptLanguage(_resolveAcceptLanguage)) {
      throw const HomeCancelledFailure();
    }
  }

  Future<HttpResponse> _sendGetProtected(
    String path,
    CatalogScope generation,
    int revision,
  ) async {
    try {
      return await sendProtected(
        method: HttpMethod.get,
        accessToken: () => _credentials.accessToken,
        checkCurrent: () => _checkRequest(generation, revision),
        renew: _auth.renew,
        send: (token) => _request(path, token, generation, revision),
      );
    } on net.NetworkFailure catch (failure) {
      throw _mapNetworkFailure(failure);
    }
  }

  Future<HttpResponse> _request(
    String path,
    String token,
    CatalogScope generation,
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
          headers: protectedHeaders(token),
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
      if (failure.isFeatureDisabled ||
          failure.isFeatureAccessDenied ||
          (path != _homePath && failure.statusCode == 404)) {
        if (path != _homePath) {
          _removeDeniedWidget(generation, path.split('/').last);
        } else {
          clearCache();
        }
      }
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
