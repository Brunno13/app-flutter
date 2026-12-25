import 'dart:async';
import 'dart:convert';

import 'package:app_flutter/features/auth/data/mappers/login_response_mapper.dart';
import 'package:app_flutter/features/auth/data/mappers/session_identity_mapper.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_cache.dart';
import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_session.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';
import 'package:app_flutter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;

/// Auth repository backed by the published session contract of API Quarkus
/// v1.2.0: `/auth/login`, `/auth/refresh`, `/auth/session` and
/// `/auth/logout`.
///
/// The HTTP client stays behind the [HttpTransport] port and the credential
/// pair stays behind [AuthSessionRecordStore] (secure storage): this adapter
/// builds requests, validates responses strictly, maps transport failures
/// onto [AuthFailure] and never exposes the credentials through the
/// contract. Renewal is serialized per session generation: concurrent 401s
/// join one exchange, a stale 401 never starts another renewal, and an
/// exchange with an uncertain outcome discards the pair instead of
/// resending the single-use token.
class QuarkusAuthRepository implements AuthRepository {
  QuarkusAuthRepository(
    this._transport,
    this._records, {
    this.timeout,
    this._profileCache,
    this._clearPreferences,
  });

  final HttpTransport _transport;
  final AuthSessionRecordStore _records;

  /// Per-request time budget; the transport default applies when null.
  final Duration? timeout;

  /// Display cache of the confirmed account; `null` without ObjectBox.
  /// Optional by design: the cache never authorizes access and never
  /// blocks a confirmed session.
  final LoginProfileCache? _profileCache;

  /// Removes local display settings on session boundaries, never on rotation.
  final void Function()? _clearPreferences;

  static const String _loginPath = '/auth/login';
  static const String _refreshPath = '/auth/refresh';
  static const String _sessionPath = '/auth/session';
  static const String _logoutPath = '/auth/logout';

  /// Headers every authentication route carries: the contract forbids
  /// caching auth traffic.
  static const Map<String, String> _authHeaders = {
    'Accept': 'application/json',
    'Cache-Control': 'no-store',
    'Pragma': 'no-cache',
  };

  /// The authorization scheme of the published contract.
  static const String _tokenScheme = 'Bearer';

  /// The headers of a protected operation: the common auth headers plus
  /// the Bearer credential of the current session.
  static Map<String, String> _authHeadersFor(String accessToken) => {
    ..._authHeaders,
    'Authorization': '$_tokenScheme $accessToken',
  };

  final StreamController<AuthSession?> _sessionChanges =
      StreamController<AuthSession?>.broadcast();
  AuthSession? _currentSession;

  /// Data-layer truth: the persisted record with the credential pair.
  /// Never published through the contract; `null` while anonymous.
  AuthSessionRecord? _record;

  // One epoch per sign-in or restore. Rotation preserves the logical
  // session. Closing it invalidates every outstanding continuation.
  int _epoch = 0;
  Future<RestoreOutcome>? _restoring;
  Future<AuthSession?>? _renewing;
  CancellationToken? _rotation;
  bool _disposed = false;

  bool _owns(int epoch) => !_disposed && epoch == _epoch;

  @override
  AuthSession? get currentSession => _currentSession;

  /// Access token of the current session for protected calls of the same
  /// API.
  ///
  /// Exposed only to the composition root, which wires it into feature
  /// adapters that share the session credential; it is never part of the
  /// [AuthRepository] contract, never readable through a resolved session
  /// and never logged. Returns null while anonymous or disposed.
  String? get sameApiAccessToken =>
      _disposed || _currentSession == null ? null : _record?.accessToken;

  /// Holder identity (textual UUID) of the current session, for the same
  /// narrow composition-root access as [sameApiAccessToken].
  String? get sameApiUserId =>
      _disposed || _currentSession == null ? null : _record?.user.id;

  @override
  Stream<AuthSession?> watchSession() async* {
    // Replay the current value and then forward every change without a
    // gap: the forwarder subscribes before the snapshot is yielded.
    final forwarder = StreamController<AuthSession?>();
    final subscription = _sessionChanges.stream.listen(
      forwarder.add,
      onDone: forwarder.close,
    );
    try {
      forwarder.add(_currentSession);
      yield* forwarder.stream;
    } finally {
      await subscription.cancel();
      await forwarder.close();
    }
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      // The server counts an attempt before checking the password and the
      // contract requires a non-whitespace value in both fields, so a
      // malformed request must not burn the rate-limit budget. Values that
      // pass the check are sent exactly as typed.
      throw const InvalidRequestFailure();
    }
    if (_disposed || _currentSession != null || _restoring != null) {
      throw const CancelledFailure();
    }
    final epoch = ++_epoch;
    final requestedAt = DateTime.now().toUtc();
    final HttpResponse response;
    try {
      response = await _transport.send(
        HttpRequest(
          method: HttpMethod.post,
          path: _loginPath,
          headers: _authHeaders,
          body: jsonEncode({'email': email, 'password': password}),
          timeout: timeout,
        ),
      );
    } on net.NetworkFailure catch (failure) {
      throw _mapFailure(failure);
    }
    if (response.statusCode != 200) {
      // The contract answers 200 only; any other success status deviates
      // from the published payload.
      throw const UnexpectedResponseFailure();
    }
    final AuthSessionRecord record;
    try {
      record = LoginResponseMapper.toRecord(
        response.bodyUtf8(),
        requestedAt: requestedAt,
      );
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (!_owns(epoch)) throw const CancelledFailure();
    if (!record.accessActiveAt(DateTime.now())) throw const TimedOutFailure();

    // A new login has no sid in its payload. Bind it to the authenticated
    // identity before persisting or exposing anything to the application.
    final AuthSessionRecord confirmed;
    try {
      confirmed = await _identify(record);
    } on net.HttpFailure catch (failure) {
      if (failure.statusCode == 429) {
        throw RateLimitedFailure(failure.retryAfter);
      }
      if (failure.statusCode == 403) throw const PermissionDeniedFailure();
      if (failure.statusCode >= 500) throw const ServiceUnavailableFailure();
      throw const UnexpectedResponseFailure();
    } on net.NetworkFailure catch (failure) {
      throw _mapFailure(failure);
    }
    if (!_owns(epoch)) throw const CancelledFailure();
    // A new login must not inherit a stale preference, even for the same UUID.
    _resetPreferences();
    try {
      await _records.save(confirmed);
    } on Object {
      throw const SecureStorageFailure();
    }
    if (!_owns(epoch)) throw const CancelledFailure();
    if (!confirmed.accessActiveAt(DateTime.now())) {
      await _discard(epoch);
      throw const TimedOutFailure();
    }
    return _publish(confirmed);
  }

  AuthSession _publish(AuthSessionRecord record) {
    _record = record;
    final session = record.toSession();
    _currentSession = session;
    // Every publish point runs right after its epoch guard with no await
    // in between, so a stale continuation can never cache late.
    _cacheProfile(record.user);
    _sessionChanges.add(session);
    return session;
  }

  // Display data only: a storage failure never blocks or fails a session.
  void _cacheProfile(AuthUser user) {
    final cache = _profileCache;
    if (cache == null) return;
    try {
      cache.save(userId: user.id, name: user.name, email: user.email);
    } on Object {
      // Fail open: the session stays confirmed without cached display data.
    }
  }

  @override
  Future<RestoreOutcome> restore() {
    if (_disposed) return Future.value(RestoreOutcome.needsLogin);
    final pending = _restoring;
    if (pending != null) return pending;
    if (_currentSession != null) {
      if (_currentSession!.isActiveAt(DateTime.now())) {
        return Future.value(RestoreOutcome.restored);
      }
      return renew().then(
        (s) => s == null ? RestoreOutcome.needsLogin : RestoreOutcome.restored,
      );
    }
    final epoch = ++_epoch;
    final task = _restore(epoch);
    _restoring = task;
    task.whenComplete(() {
      if (identical(_restoring, task)) _restoring = null;
    });
    return task;
  }

  Future<RestoreOutcome> _restore(int epoch) async {
    final AuthSessionRecord? saved;
    try {
      saved = await _records.load();
    } on Object {
      return RestoreOutcome.unconfirmed;
    }
    if (!_owns(epoch)) return RestoreOutcome.needsLogin;
    if (saved == null) {
      // Retry any interrupted or failed cache deletion on every anonymous start.
      _clearProfileCache();
      return RestoreOutcome.needsLogin;
    }
    var candidate = saved;
    _record = candidate;
    var exchanged = false;
    while (_owns(epoch)) {
      final now = DateTime.now();
      if (!candidate.isRenewableAt(now)) break;
      if (!candidate.accessActiveAt(now)) {
        if (exchanged) break;
      } else {
        try {
          final confirmed = await _identify(candidate);
          if (!_owns(epoch)) return RestoreOutcome.needsLogin;
          if (!confirmed.accessActiveAt(DateTime.now())) break;
          // Save the confirmed sid and authoritative user, including roles.
          await _records.save(confirmed);
          if (!_owns(epoch)) return RestoreOutcome.needsLogin;
          if (!confirmed.accessActiveAt(DateTime.now())) break;
          _publish(confirmed);
          return RestoreOutcome.restored;
        } on net.HttpFailure catch (failure) {
          final code = failure.statusCode;
          if (failure.isSessionRevoked ||
              code == 404 ||
              (code == 401 && exchanged)) {
            break;
          }
          if (code != 401) return RestoreOutcome.unconfirmed;
        } on net.NetworkFailure {
          return RestoreOutcome.unconfirmed;
        } on UnexpectedResponseFailure {
          break;
        } on Object {
          // The binding could not be persisted. Do not publish it.
          return RestoreOutcome.unconfirmed;
        }
      }
      // Both local expiry and a server 401 spend the same single exchange.
      exchanged = true;
      final next = await _exchange(candidate, epoch);
      if (next == null || !_owns(epoch)) break;
      candidate = next;
      _record = next;
    }
    await _discard(epoch);
    return RestoreOutcome.needsLogin;
  }

  Future<AuthSessionRecord> _identify(AuthSessionRecord expected) async {
    final response = await _transport.send(
      HttpRequest(
        method: HttpMethod.get,
        path: _sessionPath,
        headers: _authHeadersFor(expected.accessToken),
        timeout: timeout,
      ),
    );
    if (response.statusCode != 200) throw const UnexpectedResponseFailure();
    final SessionIdentity identity;
    try {
      identity = SessionIdentityMapper.toIdentity(response.bodyUtf8());
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (identity.user.id != expected.user.id ||
        !identity.expiresAt.isAtSameMomentAs(expected.sessionExpiresAt) ||
        (expected.sessionId != null &&
            expected.sessionId != identity.sessionId)) {
      throw const UnexpectedResponseFailure();
    }
    return expected.withSessionId(
      identity.sessionId,
      confirmedUser: identity.user,
    );
  }

  @override
  Future<AuthSession?> renew() {
    final record = _record;
    if (_disposed || _currentSession == null || record == null) {
      return Future.value(null);
    }
    final pending = _renewing;
    if (pending != null) return pending;
    final task = _renew(record, _epoch);
    _renewing = task;
    task.whenComplete(() {
      if (identical(_renewing, task)) _renewing = null;
    });
    return task;
  }

  Future<AuthSession?> _renew(AuthSessionRecord record, int epoch) async {
    final next = await _exchange(record, epoch);
    if (!_owns(epoch)) return null;
    if (next == null || !next.accessActiveAt(DateTime.now())) {
      await _discard(epoch);
      return null;
    }
    return _publish(next);
  }

  // Rotation only writes the candidate. A cold start still needs an
  // identity check, even after a successful exchange.
  Future<AuthSessionRecord?> _exchange(
    AuthSessionRecord record,
    int epoch,
  ) async {
    if (!_owns(epoch) || !record.isRenewableAt(DateTime.now())) return null;
    final cancel = CancellationToken();
    _rotation = cancel;
    try {
      // Retire *before* sending. Even a process kill between the HTTP call
      // and saving the successor must not replay a consumed refresh token.
      await _records.clear();
      final start = DateTime.now().toUtc();
      if (!_owns(epoch) || !record.isRenewableAt(start)) return null;
      final response = await _transport.send(
        HttpRequest(
          method: HttpMethod.post,
          path: _refreshPath,
          headers: _authHeaders,
          body: jsonEncode({'refreshToken': record.refreshToken}),
          timeout: timeout,
          cancelToken: cancel,
        ),
      );
      if (!_owns(epoch) || response.statusCode != 200) return null;
      final rotated = LoginResponseMapper.toRecord(
        response.bodyUtf8(),
        requestedAt: start,
      );
      if (rotated.user.id != record.user.id ||
          rotated.refreshToken == record.refreshToken ||
          rotated.sessionExpiresAt != record.sessionExpiresAt ||
          !rotated.accessActiveAt(DateTime.now()) ||
          !rotated.isRenewableAt(DateTime.now())) {
        return null;
      }
      final next = rotated.withSessionId(record.sessionId);
      await _records.save(next);
      return _owns(epoch) ? next : null;
    } on Object {
      // Network, decoding and persistence failures all require sign-in.
      return null;
    } finally {
      if (identical(_rotation, cancel)) _rotation = null;
    }
  }

  void _invalidate() {
    _epoch++;
    _rotation?.cancel();
    _rotation = null;
    _renewing = null;
    _restoring = null;
    _record = null;
    _currentSession = null;
  }

  Future<({LocalCleanup local, bool profileCleared})> _discard(
    int epoch,
  ) async {
    if (!_owns(epoch)) {
      return (local: LocalCleanup.failed, profileCleared: false);
    }
    _invalidate();
    final profileCleared = _clearProfileCache();
    _sessionChanges.add(null);
    late LocalCleanup local;
    try {
      await _records.clear();
      local = LocalCleanup.cleared;
    } on RecordBlockedException {
      local = LocalCleanup.blocked;
    } on Object {
      local = LocalCleanup.failed;
    }
    return (local: local, profileCleared: profileCleared);
  }

  bool _resetPreferences() {
    try {
      _clearPreferences?.call();
      return true;
    } on Object {
      return false;
    }
  }

  bool _clearProfileCache() {
    final settingsCleared = _resetPreferences();
    try {
      _profileCache?.clear();
      return settingsCleared;
    } on Object {
      return false;
    }
  }

  /// Immediately closes the local session after the transport layer receives
  /// `401` with `code: "SESSION_REVOKED"`.
  ///
  /// When [bearerToken] is provided, late responses belonging to a previous
  /// session are ignored so a new sign-in is never discarded. Does not call
  /// `POST /auth/logout` because the server already invalidated the session.
  Future<void> handleSessionRevoked({String? bearerToken}) async {
    if (_disposed || _currentSession == null) return;
    if (bearerToken != null && _record?.accessToken != bearerToken) return;
    await _discard(_epoch);
  }

  @override
  Future<LogoutOutcome> logout() async {
    final token = _record?.accessToken;
    final (:local, :profileCleared) = await _discard(_epoch);
    if (token == null) {
      return LogoutOutcome(
        Revocation.notApplicable,
        local,
        profileCleared: profileCleared,
      );
    }
    var remote = Revocation.unconfirmed;
    try {
      final response = await _transport.send(
        HttpRequest(
          method: HttpMethod.post,
          path: _logoutPath,
          headers: _authHeadersFor(token),
          timeout: timeout,
        ),
      );
      if (response.statusCode == 204) remote = Revocation.confirmed;
    } on net.NetworkFailure {
      // The local session is already closed. Never retry logout.
    }
    return LogoutOutcome(remote, local, profileCleared: profileCleared);
  }

  void dispose() {
    _disposed = true;
    _invalidate();
    _sessionChanges.close();
  }

  AuthFailure _mapFailure(net.NetworkFailure failure) {
    return switch (failure) {
      net.HttpFailure(statusCode: final code, retryAfter: final retryAfter) =>
        _mapStatus(code, retryAfter),
      net.TimeoutFailure() => const TimedOutFailure(),
      net.CancelledFailure() => const CancelledFailure(),
      net.UnavailableFailure() => const ConnectionFailedFailure(),
      net.UnknownFailure() => const UnexpectedResponseFailure(),
    };
  }

  AuthFailure _mapStatus(int code, Duration? retryAfter) {
    return switch (code) {
      400 => const InvalidRequestFailure(),
      401 => const InvalidCredentialsFailure(),
      403 => const PermissionDeniedFailure(),
      429 => RateLimitedFailure(retryAfter),
      _ when code >= 500 => const ServiceUnavailableFailure(),
      _ => const UnexpectedResponseFailure(),
    };
  }
}
