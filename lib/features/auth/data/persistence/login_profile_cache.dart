import 'package:app_flutter/features/auth/data/persistence/login_profile_entity.dart';
import 'package:app_flutter/objectbox.g.dart';

/// Caches the display data of the signed-in account in ObjectBox.
///
/// One row exists per environment and API base URL and every confirmed
/// session replaces it, so an account switch never leaves the previous
/// account's data behind. The cache holds display data only: it never
/// authorizes access and its failures never block a confirmed session.
/// Operations are synchronous, so the epoch guards of the repository can
/// never interleave with a write.
class LoginProfileCache {
  LoginProfileCache(
    Store store, {
    required String environment,
    required Uri baseUrl,
  }) : this.lazy(() => store, environment: environment, baseUrl: baseUrl);

  LoginProfileCache.lazy(
    this._open, {
    required String environment,
    required Uri baseUrl,
  }) : _scope = 'login-profile:$environment:${_normalize(baseUrl)}';

  final Store Function() _open;
  Store get _store => _open();
  final String _scope;

  static String _normalize(Uri baseUrl) {
    final text = baseUrl.toString();
    return text.endsWith('/') ? text.substring(0, text.length - 1) : text;
  }

  Box<LoginProfileEntity> get _box => _store.box<LoginProfileEntity>();

  /// Require the full identity even though a new login replaces older rows.
  LoginProfileEntity? load(String userId) {
    final query = _box
        .query(
          LoginProfileEntity_.scope.equals(_scope, caseSensitive: true) &
              LoginProfileEntity_.userId.equals(userId, caseSensitive: true),
        )
        .build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }

  /// Stores the display data of [userId], replacing any previous account.
  void save({
    required String userId,
    required String name,
    required String email,
  }) {
    _store.runInTransaction(TxMode.write, () {
      _removeScoped();
      _box.put(
        LoginProfileEntity(
          scope: _scope,
          userId: userId,
          name: name,
          email: email,
        ),
      );
    });
  }

  /// Erases the cached account of this scope.
  void clear() {
    _store.runInTransaction(TxMode.write, _removeScoped);
  }

  void _removeScoped() {
    final query = _box
        .query(LoginProfileEntity_.scope.equals(_scope, caseSensitive: true))
        .build();
    try {
      for (final id in query.findIds()) {
        _box.remove(id);
      }
    } finally {
      query.close();
    }
  }
}
