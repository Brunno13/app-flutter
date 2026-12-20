import 'dart:async';
import 'dart:convert';

import 'package:app_flutter/features/auth/data/mappers/login_response_mapper.dart';
import 'package:app_flutter/features/auth/data/mappers/session_identity_mapper.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_session.dart';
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
  QuarkusAuthRepository(this._transport, this._records, {this.timeout});

  final HttpTransport _transport;
  final AuthSessionRecordStore _records;

  /// Per-request time budget; the transport default applies when null.
  final Duration? timeout;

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

  /// Incremented on every local session change, so a late login response
  /// cannot restore a session that was closed while the request was in
  /// flight, and a stale 401 cannot trigger another renewal.
  int _generation = 0;

  /// The one in-flight renewal, shared by every joiner.
  Completer<AuthSession?>? _refreshCompleter;
  CancellationToken? _refreshCancellation;

  @override
  AuthSession? get currentSession => _currentSession;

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
    final generation = _generation;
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
    if (generation != _generation) {
      // A logout closed the session while the request was in flight; the
      // late response must not restore it.
      throw const CancelledFailure();
    }
    if (!record.accessActiveAt(DateTime.now().toUtc())) {
      throw const TimedOutFailure();
    }

    // A session never becomes current without a persisted record: the app
    // restores from secure storage, so an unpersisted pair would occupy
    // the signed-in state now and vanish at the next start.
    try {
      await _records.save(record);
    } on Object {
      throw const SecureStorageFailure();
    }
    if (generation != _generation) {
      // The session closed while the record was persisted. Remove the
      // orphan only while no newer session owns the record; a superseded
      // pair is rejected by verification at the next start anyway.
      if (_record == null) {
        try {
          await _records.clear();
        } on Object {
          // Best effort: the orphan can never resurface as an active
          // session because restoration verifies it against the server.
        }
      }
      throw const CancelledFailure();
    }
    _generation++;
    _record = record;
    _currentSession = record.toSession();
    _sessionChanges.add(_currentSession);
    return _currentSession!;
  }

  @override
  Future<RestoreOutcome> restore() async {
    if (_currentSession != null) return RestoreOutcome.restored;

    final AuthSessionRecord record;
    try {
      final loaded = await _records.load();
      if (loaded == null) {
        // Absent or corrupted: the device holds no usable session.
        return RestoreOutcome.needsLogin;
      }
      record = loaded;
    } on Object {
      // Storage read failed: block private access while identity cannot be
      // confirmed, and keep the record for a later start.
      return RestoreOutcome.unconfirmed;
    }

    // Adopt the record: its credential is only used to verify the session
    // against the server, never trusted on its own.
    _record = record;
    if (!record.isRenewableAt(DateTime.now().toUtc())) {
      // Beyond the renewal window: the session cannot come back.
      await _discardPair();
      return RestoreOutcome.needsLogin;
    }

    if (!record.accessActiveAt(DateTime.now().toUtc())) {
      // Expired access with an eligible renewal: exchange once, then
      // confirm. A failed or lost exchange discards the pair.
      final renewed = await _renew(_generation);
      if (renewed == null) {
        return RestoreOutcome.needsLogin;
      }
    }

    final check = await _verifyIdentity(_generation);
    return await switch (check) {
      _IdentityConfirmed(sessionId: final sessionId) => _confirmRestored(
        sessionId,
      ),
      // The identity cannot be confirmed: the stored pair never proved
      // itself against the server and is discarded; a new login is
      // required.
      _IdentityRejected() => _discardPair().then(
        (_) => RestoreOutcome.needsLogin,
      ),
      _IdentityUnconfirmed() => RestoreOutcome.unconfirmed,
    };
  }

  @override
  Future<AuthSession?> renew() => _renew(_generation);

  @override
  Future<LogoutOutcome> logout() async {
    // Invalidate pending work first: a late login or rotation response
    // must never reopen a closed session.
    _generation++;
    _refreshCancellation?.cancel();
    _refreshCancellation = null;

    final record = _record;
    final accessToken = record?.accessToken;

    // Clear the local state even without network.
    _record = null;
    _currentSession = null;
    _sessionChanges.add(null);
    try {
      await _records.clear();
    } on Object {
      // Storage deletion failed: the stored pair can never resurface as an
      // active session (the next restoration verifies it against the
      // server), so the local state stays closed either way.
    }

    if (accessToken == null) {
      // No credential was ever held: the requested end state holds.
      return LogoutOutcome.revoked;
    }

    // Send the available JWT exactly once. Only a 204 confirms the
    // revocation; the token is never kept to retry later.
    try {
      final response = await _transport.send(
        HttpRequest(
          method: HttpMethod.post,
          path: _logoutPath,
          headers: _authHeadersFor(accessToken),
          timeout: timeout,
        ),
      );
      return response.statusCode == 204
          ? LogoutOutcome.revoked
          : LogoutOutcome.unconfirmed;
    } on net.NetworkFailure {
      return LogoutOutcome.unconfirmed;
    }
  }

  /// Closes the session broadcast; watchers observe the stream completing.
  /// The repository must not be used afterwards. The container disposes
  /// the adapter together with the transport (composition root).
  void dispose() {
    _generation++;
    _refreshCancellation?.cancel();
    _refreshCancellation = null;
    _record = null;
    _currentSession = null;
    _sessionChanges.close();
  }

  /// One shared exchange per session generation. Joiners whose 401 was
  /// raised against the current access wait for the single operation; a
  /// stale generation never starts another renewal — it gets the current
  /// state back so the caller retries at most once or gives up.
  Future<AuthSession?> _renew(int accessGeneration) {
    if (accessGeneration != _generation) {
      return Future<AuthSession?>.value(_currentSession);
    }
    final existing = _refreshCompleter;
    if (existing != null) return existing.future;

    final completer = Completer<AuthSession?>();
    _refreshCompleter = completer;
    final cancellation = CancellationToken();
    _refreshCancellation = cancellation;
    unawaited(
      _runRenewal(accessGeneration, cancellation).then(
        (session) {
          _refreshCompleter = null;
          _refreshCancellation = null;
          if (!completer.isCompleted) completer.complete(session);
        },
        onError: (Object _, StackTrace _) {
          _refreshCompleter = null;
          _refreshCancellation = null;
          if (!completer.isCompleted) completer.complete(null);
        },
      ),
    );
    return completer.future;
  }

  Future<AuthSession?> _runRenewal(
    int generation,
    CancellationToken cancellation,
  ) async {
    if (generation != _generation) {
      return null;
    }
    final record = _record;
    if (record == null) {
      return null;
    }
    if (!record.isRenewableAt(DateTime.now().toUtc())) {
      // The renewal window closed while the exchange was pending.
      await _discardPair();
      return null;
    }

    final HttpResponse response;
    try {
      response = await _transport.send(
        HttpRequest(
          method: HttpMethod.post,
          path: _refreshPath,
          headers: _authHeaders,
          body: jsonEncode({'refreshToken': record.refreshToken}),
          timeout: timeout,
          cancelToken: cancellation,
        ),
      );
    } on net.NetworkFailure {
      // The outcome is uncertain: the server may already have consumed the
      // single-use token. Re-sending it would revoke the active chain, so
      // the pair is discarded and a new login is required — this includes
      // timeouts, cancellation, 5xx and any other transport failure.
      if (generation != _generation) return null;
      await _discardPair();
      return null;
    }

    if (response.statusCode != 200) {
      // 400, 401, 5xx and anything else: the rejected pair never comes
      // back, and the exchange is never repeated automatically.
      if (generation != _generation) return null;
      await _discardPair();
      return null;
    }

    final AuthSessionRecord rotated;
    try {
      rotated = LoginResponseMapper.toRecord(
        response.bodyUtf8(),
        requestedAt: DateTime.now().toUtc(),
      );
    } on UnexpectedResponseFailure {
      // An invalid rotation payload is an uncertain outcome: the old token
      // may be consumed, so the pair is discarded like a lost response.
      if (generation != _generation) return null;
      await _discardPair();
      return null;
    }
    if (rotated.user.id != record.user.id) {
      // Identity divergence: never adopt a rotation for another account.
      if (generation != _generation) return null;
      await _discardPair();
      return null;
    }
    // Rotation keeps the same server-side session: carry the confirmed
    // session identifier over to the rotated record.
    final confirmedSessionId = record.sessionId;
    final successor = confirmedSessionId == null
        ? rotated
        : rotated.withSessionId(confirmedSessionId);

    // Publish only after the rotated pair is persisted.
    if (generation != _generation) return null;
    try {
      await _records.save(successor);
    } on Object {
      // Persistence failed: the pair cannot be trusted across restarts and
      // the old token may be consumed — discard and require login.
      if (generation != _generation) return null;
      await _discardPair();
      return null;
    }
    if (generation != _generation) {
      // A logout landed while the pair was persisted. Remove the orphan so
      // a closed session never resurfaces; a newer session owns the record
      // and keeps its own value.
      if (_record == null) {
        try {
          await _records.clear();
        } on Object {
          // Best effort: the orphan can never resurface as an active
          // session because restoration verifies it against the server.
        }
      }
      return null;
    }
    _generation++;
    _record = successor;
    _currentSession = successor.toSession();
    _sessionChanges.add(_currentSession);
    return _currentSession;
  }

  /// Confirms the restored identity: binds the confirmed session
  /// identifier to the record and publishes the session.
  Future<RestoreOutcome> _confirmRestored(String confirmedSessionId) async {
    final record = _record;
    if (record == null) return RestoreOutcome.needsLogin;
    var toStore = record;
    if (record.sessionId == null) {
      // Bind the confirmed session identifier so a later restoration can
      // validate the pairing instead of trusting the device blindly.
      toStore = record.withSessionId(confirmedSessionId);
      try {
        await _records.save(toStore);
      } on Object {
        // The identity was confirmed but the binding could not be stored;
        // the session works now and the next start re-verifies.
      }
    }
    _generation++;
    _record = toStore;
    _currentSession = toStore.toSession();
    _sessionChanges.add(_currentSession);
    return RestoreOutcome.restored;
  }

  /// Confirms the current record against `GET /auth/session`, renewing at
  /// most once on a 401 and repeating the safe read at most once.
  Future<_IdentityCheck> _verifyIdentity(int generation) async {
    final initial = _record;
    if (initial == null) return const _IdentityRejected();
    var current = initial;
    var attempt = 0;
    while (true) {
      attempt++;
      final HttpResponse response;
      try {
        response = await _sendSessionIdentity(current.accessToken);
      } on net.HttpFailure catch (failure) {
        switch (failure.statusCode) {
          case 401:
            if (attempt > 1) {
              // Persistent rejection: the session cannot be confirmed and
              // the caller discards the pair.
              return const _IdentityRejected();
            }
            // The access was rejected: renew once when eligible, then
            // repeat this safe read once with the new credential.
            final renewed = await _renew(generation);
            if (renewed == null) return const _IdentityRejected();
            final latest = _record;
            if (latest == null) return const _IdentityRejected();
            current = latest;
            continue;
          case 404:
            // The session could not be confirmed; the caller discards
            // the pair.
            return const _IdentityRejected();
          case 403:
            // Respect the missing permission: no renewal, no automatic
            // retry. The identity stays unconfirmed.
            return const _IdentityUnconfirmed();
          default:
            // 429, 5xx and other statuses: temporary unavailability.
            return const _IdentityUnconfirmed();
        }
      } on net.NetworkFailure {
        // The query is unavailable: keep the identity unconfirmed and do
        // not schedule automatic retries.
        return const _IdentityUnconfirmed();
      }
      return _interpretIdentity(response, current);
    }
  }

  Future<HttpResponse> _sendSessionIdentity(String accessToken) {
    return _transport.send(
      HttpRequest(
        method: HttpMethod.get,
        path: _sessionPath,
        headers: _authHeadersFor(accessToken),
        timeout: timeout,
      ),
    );
  }

  /// Validates the identity response against the record: user UUID,
  /// session identifier and absolute deadline must all agree, compared as
  /// instants and never as formatted text.
  _IdentityCheck _interpretIdentity(
    HttpResponse response,
    AuthSessionRecord expected,
  ) {
    if (response.statusCode != 200) {
      // A success status that deviates from the documented 200 cannot
      // confirm the session.
      return const _IdentityUnconfirmed();
    }
    final SessionIdentity identity;
    try {
      identity = SessionIdentityMapper.toIdentity(response.bodyUtf8());
    } on UnexpectedResponseFailure {
      // A malformed identity payload cannot confirm the session.
      return const _IdentityRejected();
    }
    if (identity.user.id != expected.user.id) {
      return const _IdentityRejected();
    }
    if (!identity.expiresAt.isAtSameMomentAs(expected.sessionExpiresAt)) {
      return const _IdentityRejected();
    }
    final known = expected.sessionId;
    if (known != null && known != identity.sessionId) {
      return const _IdentityRejected();
    }
    return _IdentityConfirmed(identity.sessionId);
  }

  /// Closes the current session locally and discards the stored pair.
  /// Callers invoke it only when the current generation is theirs.
  Future<void> _discardPair() async {
    _generation++;
    _record = null;
    _currentSession = null;
    _sessionChanges.add(null);
    try {
      await _records.clear();
    } on Object {
      // Storage deletion failed: the stored pair can never resurface as an
      // active session (the next restoration verifies it against the
      // server), so the local state stays closed either way.
    }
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

/// Result of confirming the persisted identity against `GET /auth/session`.
sealed class _IdentityCheck {
  const _IdentityCheck();
}

/// The server confirmed the session; [sessionId] binds the record.
final class _IdentityConfirmed extends _IdentityCheck {
  const _IdentityConfirmed(this.sessionId);

  final String sessionId;
}

/// The session cannot be confirmed; the local state must be discarded.
final class _IdentityRejected extends _IdentityCheck {
  const _IdentityRejected();
}

/// The query was unavailable; keep the record and the identity
/// unconfirmed.
final class _IdentityUnconfirmed extends _IdentityCheck {
  const _IdentityUnconfirmed();
}
