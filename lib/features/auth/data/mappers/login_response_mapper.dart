import 'dart:convert';

import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';

import 'auth_user_parser.dart';
import 'utc_instant_parser.dart';

/// Maps the `/auth/login` and `/auth/refresh` response body — the same
/// `PersistedLoginResponse` schema — onto the persisted session record.
///
/// Pure Data helper: validates the contract strictly, all seven fields,
/// the token bounds, the identity and the three deadlines — and throws
/// [UnexpectedResponseFailure] for any missing, mistyped, empty or
/// out-of-range field. A partial response never becomes a renewable
/// session, and the three deadlines stay separate: the access bound is
/// computed from the request start, the renewal deadline and the absolute
/// session deadline come from the server. Server error bodies never reach
/// this mapper; only the successful payload does.
abstract final class LoginResponseMapper {
  /// Upper bound of the published `expiresIn` contract, in seconds.
  static const maxExpiresInSeconds = 3600;

  /// Inclusive length bounds of the opaque refresh token accepted by the
  /// API input schema.
  static const minRefreshTokenLength = 32;
  static const maxRefreshTokenLength = 128;

  static final RegExp _nonWhitespace = RegExp(r'\S');

  static AuthSessionRecord toRecord(
    String body, {
    required DateTime requestedAt,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (decoded is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }

    final accessToken = decoded['accessToken'];
    if (accessToken is! String || accessToken.trim().isEmpty) {
      throw const UnexpectedResponseFailure();
    }
    if (decoded['tokenType'] != 'Bearer') {
      throw const UnexpectedResponseFailure();
    }
    final expiresIn = decoded['expiresIn'];
    if (expiresIn is! int || expiresIn < 1 || expiresIn > maxExpiresInSeconds) {
      throw const UnexpectedResponseFailure();
    }

    final refreshToken = decoded['refreshToken'];
    if (refreshToken is! String ||
        refreshToken.length < minRefreshTokenLength ||
        refreshToken.length > maxRefreshTokenLength ||
        !_nonWhitespace.hasMatch(refreshToken)) {
      throw const UnexpectedResponseFailure();
    }

    final refreshExpiresAt = _instant(decoded['refreshTokenExpiresAt']);
    final sessionExpiresAt = _instant(decoded['sessionExpiresAt']);
    if (refreshExpiresAt == null || sessionExpiresAt == null) {
      throw const UnexpectedResponseFailure();
    }
    // The effective renewal deadline is the earlier of idle inactivity and
    // the absolute limit; it can never outlive the session itself.
    if (!refreshExpiresAt.isAfter(requestedAt) ||
        refreshExpiresAt.isAfter(sessionExpiresAt)) {
      throw const UnexpectedResponseFailure();
    }

    final user = AuthUserParser.parse(decoded['user']);

    // The server issues the credential during the request. Use the start
    // as a conservative bound so network latency cannot extend validity.
    return AuthSessionRecord(
      user: user,
      sessionId: null,
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessIssuedAt: requestedAt,
      accessExpiresAt: requestedAt.add(Duration(seconds: expiresIn)),
      refreshExpiresAt: refreshExpiresAt,
      sessionExpiresAt: sessionExpiresAt,
    );
  }

  static DateTime? _instant(Object? value) =>
      value is String ? UtcInstantParser.parse(value) : null;
}
