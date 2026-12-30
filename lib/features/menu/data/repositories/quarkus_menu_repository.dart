import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/menu/data/mappers/menu_response_mapper.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache.dart';
import 'package:app_flutter/features/menu/data/repositories/menu_call_credentials.dart';
import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/features/menu/domain/repositories/menu_repository.dart';
import 'package:app_flutter/shared/data/network/feature_read_backoff.dart';
import 'package:app_flutter/shared/data/network/protected_request.dart';
import 'package:app_flutter/shared/data/persistence/catalog_snapshots.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/network/session_generation.dart';

/// Synchronizes a localized, account-scoped display snapshot.
class QuarkusMenuRepository implements MenuRepository {
  QuarkusMenuRepository(
    this._transport,
    this._auth,
    this._credentials, {
    this.timeout,
    FeatureReadBackoff? backoff,
    this._resolveAcceptLanguage,
    MenuCache? cache,
    this._invalidateRelated,
  }) : _snapshots = CatalogSnapshots<MenuCatalog>(cache),
       _backoff = backoff ?? FeatureReadBackoff();

  static const String _menuPath = '/app/menu';

  final HttpTransport _transport;
  final auth.AuthRepository _auth;
  final MenuCallCredentials _credentials;
  final Duration? timeout;
  final FeatureReadBackoff _backoff;
  final String? Function()? _resolveAcceptLanguage;
  final CatalogSnapshots<MenuCatalog> _snapshots;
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
  MenuCatalog? readCachedMenu() {
    final scope = _activeScope();
    return scope == null ? null : _snapshots.read(scope);
  }

  @override
  Stream<MenuCatalog?> watchMenu() {
    final scope = _activeScope();
    if (scope == null) return Stream.value(null);
    return _snapshots
        .watch(scope)
        .map((value) => scope.matches(_activeScope()) ? value : null);
  }

  CatalogScope _requireGeneration() =>
      _activeScope() ?? (throw const MenuUnauthorizedFailure());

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

  MenuCatalog _persist(CatalogScope scope, MenuCatalog snapshot) {
    try {
      return _snapshots.write(scope, snapshot);
    } on Object {
      throw const MenuUnexpectedFailure();
    }
  }

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    final generation = _requireGeneration();
    if (!forceRefresh) {
      final cached = _snapshots.read(generation);
      if (cached != null) return cached;
    }

    final revision = ++_snapshots.revision;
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
    return _persist(generation, catalog);
  }

  void _checkRequest(CatalogScope generation, int revision) {
    if (!_ownsGeneration(generation)) throw const MenuUnauthorizedFailure();
    if (revision != _snapshots.revision ||
        generation.language !=
            effectiveAcceptLanguage(_resolveAcceptLanguage)) {
      throw const MenuCancelledFailure();
    }
  }

  Future<HttpResponse> _sendGetProtected(
    CatalogScope generation,
    int revision,
  ) async {
    try {
      return await sendProtected(
        method: HttpMethod.get,
        accessToken: () => _credentials.accessToken,
        checkCurrent: () => _checkRequest(generation, revision),
        renew: _auth.renew,
        send: (token) => _request(_menuPath, token, generation, revision),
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
    if (remaining != null) throw MenuRateLimitedFailure(retryAfter: remaining);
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
      if (failure.isFeatureDisabled || failure.isFeatureAccessDenied) {
        clearCache();
      }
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
