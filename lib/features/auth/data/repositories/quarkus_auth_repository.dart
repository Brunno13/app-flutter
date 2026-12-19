import 'dart:async';
import 'dart:convert';

import 'package:app_flutter/features/auth/data/mappers/login_response_mapper.dart';
import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_session.dart';
import 'package:app_flutter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;

/// Auth repository backed by the published `/auth/login` contract.
///
/// The HTTP client stays behind the [HttpTransport] port: this adapter
/// only builds requests, validates responses through [LoginResponseMapper]
/// and maps transport failures onto [AuthFailure]. The access credential
/// is treated as opaque: it is never logged, persisted or exposed through
/// the contract. Phase 1 keeps no token between calls because the current
/// API offers no protected USER operation that could consume it —
/// retention arrives with the first protected call, still in memory only.
class QuarkusAuthRepository implements AuthRepository {
  QuarkusAuthRepository(this._transport, {this.timeout});

  final HttpTransport _transport;

  /// Per-request time budget; the transport default applies when null.
  final Duration? timeout;

  static const String _loginPath = '/auth/login';

  final StreamController<AuthSession?> _sessionChanges =
      StreamController<AuthSession?>.broadcast();
  AuthSession? _currentSession;

  @override
  AuthSession? get currentSession => _currentSession;

  /// Incremented on every local session change, so a late login response
  /// cannot restore a session that was closed while the request was in
  /// flight.
  int _generation = 0;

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
          headers: const {'Accept': 'application/json'},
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
    final AuthSession session;
    try {
      session = LoginResponseMapper.toSession(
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
    if (!session.isActiveAt(DateTime.now())) throw const TimedOutFailure();
    _generation++;
    _currentSession = session;
    _sessionChanges.add(session);
    return session;
  }

  @override
  Future<void> logout() async {
    _generation++;
    _currentSession = null;
    _sessionChanges.add(null);
  }

  /// Closes the session broadcast; watchers observe the stream completing.
  /// The repository must not be used afterwards. The container disposes
  /// the adapter together with the transport (composition root).
  void dispose() {
    _generation++;
    _currentSession = null;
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
