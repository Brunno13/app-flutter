import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/security/data/mappers/active_sessions_mapper.dart';
import 'package:app_flutter/features/security/data/repositories/security_call_credentials.dart';
import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;

/// Session generation captured at the start of an operation (simple class
/// instead of a named record literal for Opengrep 2.1.0 compatibility).
class _SessionGeneration {
  const _SessionGeneration(this.userId, this.sessionId);

  final String userId;
  final String? sessionId;
}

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

  static Map<String, String> _headersFor(
    String accessToken, {
    String? contentType,
  }) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Cache-Control': 'no-store',
      'Pragma': 'no-cache',
      'Authorization': 'Bearer $accessToken',
    };
    if (contentType != null) headers['Content-Type'] = contentType;
    return headers;
  }

  _SessionGeneration _requireGeneration() {
    final session = _auth.currentSession;
    final userId = _credentials.userId;
    if (session == null || userId == null || session.user.id != userId) {
      throw const SessionRevokedFailure();
    }
    return _SessionGeneration(userId, session.sessionId);
  }

  bool _ownsGeneration(_SessionGeneration generation) {
    final session = _auth.currentSession;
    return session != null &&
        session.user.id == generation.userId &&
        session.sessionId == generation.sessionId &&
        _credentials.userId == generation.userId;
  }

  Future<HttpResponse> _send(
    HttpMethod method,
    String path, {
    Map<String, String> queryParameters = const {},
    String? contentType,
    String? body,
  }) async {
    final token = _credentials.accessToken;
    if (token == null) throw const SessionRevokedFailure();
    return _transport.send(
      HttpRequest(
        method: method,
        path: path,
        queryParameters: queryParameters,
        headers: _headersFor(token, contentType: contentType),
        body: body,
        timeout: timeout,
      ),
    );
  }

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
      if (code == 404) return const SessionRevokedFailure();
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
    required _SessionGeneration generation,
    required bool retryOnRenewal,
    Map<String, String> queryParameters = const {},
    String? contentType,
    String? body,
  }) async {
    try {
      return await _send(
        method,
        path,
        queryParameters: queryParameters,
        contentType: contentType,
        body: body,
      );
    } on net.HttpFailure catch (failure) {
      if (failure.isSessionRevoked) throw const SessionRevokedFailure();
      if (failure.statusCode != 401) throw _mapNetworkFailure(failure);
      final renewed = await _tryRenew(generation);
      if (!renewed) throw const SessionRevokedFailure();
      if (!retryOnRenewal) throw const SessionRenewedRetryFailure();
      try {
        return await _send(
          method,
          path,
          queryParameters: queryParameters,
          contentType: contentType,
          body: body,
        );
      } on net.HttpFailure catch (retryFailure) {
        if (retryFailure.isSessionRevoked ||
            retryFailure.statusCode == 401 ||
            retryFailure.statusCode == 404) {
          throw const SessionRevokedFailure();
        }
        throw _mapNetworkFailure(retryFailure);
      } on net.NetworkFailure catch (retryFailure) {
        throw _mapNetworkFailure(retryFailure);
      }
    } on net.NetworkFailure catch (failure) {
      throw _mapNetworkFailure(failure);
    }
  }

  Future<bool> _tryRenew(_SessionGeneration generation) async {
    auth.AuthSession? renewed;
    try {
      renewed = await _auth.renew();
    } on Object {
      renewed = null;
    }
    return renewed != null && _ownsGeneration(generation);
  }

  @override
  Future<List<ActiveSession>> listSessions() async {
    final generation = _requireGeneration();
    final response = await _sendProtected(
      HttpMethod.get,
      _sessionsPath,
      generation: generation,
      retryOnRenewal: true,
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
      retryOnRenewal: false,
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
      retryOnRenewal: false,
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
    try {
      final response = await _send(
        HttpMethod.put,
        _passwordPath,
        contentType: 'application/json',
        body: payload,
      );
      if (!_ownsGeneration(generation)) throw const CancelledFailure();
      if (response.statusCode != 204) throw const UnexpectedResponseFailure();
    } on net.HttpFailure catch (failure) {
      if (failure.isSessionRevoked) {
        throw const SessionRevokedFailure();
      }
      if (failure.statusCode == 401) {
        await _handlePasswordUnauthorized(generation);
      }
      throw _mapNetworkFailure(failure);
    } on net.NetworkFailure catch (failure) {
      throw _mapNetworkFailure(failure);
    }
  }

  /// Resolves the ambiguity of `401` on `PUT /auth/password` by probing the
  /// current access token against `GET /auth/session` (without renewing).
  Future<Never> _handlePasswordUnauthorized(
    _SessionGeneration generation,
  ) async {
    try {
      final probe = await _send(HttpMethod.get, _sessionPath);
      if (!_ownsGeneration(generation)) throw const CancelledFailure();
      if (probe.statusCode == 200) {
        throw const IncorrectCurrentPasswordFailure();
      }
      if (probe.statusCode == 404) {
        throw const SessionRevokedFailure();
      }
      throw const UnexpectedResponseFailure();
    } on net.HttpFailure catch (probeFailure) {
      if (probeFailure.isSessionRevoked || probeFailure.statusCode == 404) {
        throw const SessionRevokedFailure();
      }
      if (probeFailure.statusCode == 401) {
        final renewed = await _tryRenew(generation);
        if (!renewed) throw const SessionRevokedFailure();
        throw const SessionRenewedRetryFailure();
      }
      throw _mapNetworkFailure(probeFailure);
    } on net.NetworkFailure catch (probeFailure) {
      throw _mapNetworkFailure(probeFailure);
    }
  }
}
