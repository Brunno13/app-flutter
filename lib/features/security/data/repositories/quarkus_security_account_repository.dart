import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/security/data/mappers/active_sessions_mapper.dart';
import 'package:app_flutter/features/security/data/repositories/security_call_credentials.dart';
import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/shared/data/network/protected_request.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/network/session_generation.dart';

/// Security account repository backed by API Quarkus v1.5.0 (AQK-13):
/// `GET /auth/sessions`, `DELETE /auth/sessions/{id}`,
/// `DELETE /auth/sessions?includeCurrent=false` and `PUT /auth/password`.
class QuarkusSecurityAccountRepository implements SecurityAccountRepository {
  QuarkusSecurityAccountRepository(
    this._transport,
    this._auth,
    this._credentials, {
    this.timeout,
  });

  final HttpTransport _transport;
  final auth.AuthRepository _auth;
  final SecurityCallCredentials _credentials;
  final Duration? timeout;

  static const String _sessionPath = '/auth/session';
  static const String _sessionsPath = '/auth/sessions';
  static const String _passwordPath = '/auth/password';

  SessionGeneration? _generation() {
    final session = _auth.currentSession;
    return SessionGeneration.capture(
      session?.user.id,
      session?.sessionId,
      _credentials.userId,
    );
  }

  SessionGeneration _requireGeneration() =>
      _generation() ?? (throw const SessionRevokedFailure());
  bool _ownsGeneration(SessionGeneration generation) =>
      generation.matches(_generation());

  SecurityFailure _mapNetworkFailure(net.NetworkFailure failure) {
    if (failure is net.TimeoutFailure) return const TimedOutFailure();
    if (failure is net.CancelledFailure) return const CancelledFailure();
    if (failure is net.UnavailableFailure) {
      return const ConnectionFailedFailure();
    }
    if (failure is net.UnknownFailure) {
      return const UnexpectedResponseFailure();
    }
    if (failure is net.HttpFailure) {
      final code = failure.statusCode;
      if (code == 400) return const InvalidRequestFailure();
      if (code == 401 || code == 404) return const SessionRevokedFailure();
      if (code == 429) {
        return PasswordRateLimitedFailure(retryAfter: failure.retryAfter);
      }
      if (code >= 500) return const ServiceUnavailableFailure();
    }
    return const UnexpectedResponseFailure();
  }

  Future<HttpResponse> _sendProtected(
    HttpMethod method,
    String path, {
    required SessionGeneration generation,
    Map<String, String> queryParameters = const {},
    String? contentType,
    String? body,
  }) async {
    void checkCurrent() {
      if (!_ownsGeneration(generation)) throw const CancelledFailure();
    }

    try {
      return await sendProtected(
        method: method,
        accessToken: () => _credentials.accessToken,
        checkCurrent: checkCurrent,
        renew: _auth.renew,
        beforeRenewal: path == _passwordPath
            ? (token) => _probePassword(token, checkCurrent)
            : null,
        send: (token) => _transport.send(
          HttpRequest(
            method: method,
            path: path,
            queryParameters: queryParameters,
            headers: protectedHeaders(token, contentType: contentType),
            body: body,
            timeout: timeout,
            bypassPendingSync: true,
          ),
        ),
      );
    } on ManualRetryRequired {
      throw const SessionRenewedRetryFailure();
    } on net.NetworkFailure catch (failure) {
      checkCurrent();
      throw _mapNetworkFailure(failure);
    }
  }

  // A password 401 can mean an incorrect password. Check the very same
  // credential once before allowing a renewal, never replay the PUT.
  Future<void> _probePassword(
    String token,
    void Function() checkCurrent,
  ) async {
    try {
      final probe = await _transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: _sessionPath,
          headers: protectedHeaders(token),
          timeout: timeout,
          bypassPendingSync: true,
        ),
      );
      checkCurrent();
      if (probe.statusCode == 200) {
        throw const IncorrectCurrentPasswordFailure();
      }
      if (probe.statusCode == 404) throw const SessionRevokedFailure();
      throw const UnexpectedResponseFailure();
    } on net.HttpFailure catch (failure) {
      checkCurrent();
      if (failure.isSessionRevoked || failure.statusCode != 401) rethrow;
    }
  }

  @override
  Future<List<ActiveSession>> listSessions() async {
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.get,
      _sessionsPath,
      generation: generation,
    );
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    if (response.statusCode != 200) throw const UnexpectedResponseFailure();
    final String body;
    try {
      body = response.bodyUtf8();
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    return ActiveSessionsMapper.parseList(body);
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    if (!ActiveSessionsMapper.isValidUuid(sessionId)) {
      throw const InvalidSessionIdFailure();
    }
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.delete,
      '$_sessionsPath/$sessionId',
      generation: generation,
    );
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    if (response.statusCode != 204) throw const UnexpectedResponseFailure();
  }

  @override
  Future<void> revokeOtherSessions() async {
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.delete,
      _sessionsPath,
      queryParameters: const {'includeCurrent': 'false'},
      generation: generation,
    );
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    if (response.statusCode != 204) throw const UnexpectedResponseFailure();
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final policyError = SecurityPasswordPolicy.validate(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (policyError != null) throw policyError;

    final generation = _requireGeneration();
    final payload = jsonEncode({
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    final response = await _sendProtected(
      HttpMethod.put,
      _passwordPath,
      generation: generation,
      contentType: 'application/json',
      body: payload,
    );
    if (!_ownsGeneration(generation)) throw const CancelledFailure();
    if (response.statusCode != 204) throw const UnexpectedResponseFailure();
  }
}
