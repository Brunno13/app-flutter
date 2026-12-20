import 'dart:convert';

import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';

import 'auth_user_parser.dart';
import 'textual_uuid.dart';
import 'utc_instant_parser.dart';

/// The validated identity of a live session, mapped from the
/// `SessionIdentityResponse` of `GET /auth/session`.
class SessionIdentity {
  const SessionIdentity({
    required this.user,
    required this.sessionId,
    required this.expiresAt,
  });

  final AuthUser user;

  /// Identifier of the server-side session; corresponds to the `sid` claim
  /// and is distinct from [AuthUser.id].
  final String sessionId;

  /// Absolute session deadline reported by the server. It corresponds to
  /// `sessionExpiresAt` of the login/refresh payload, never to the local
  /// access bound.
  final DateTime expiresAt;
}

/// Maps the `GET /auth/session` success body onto [SessionIdentity].
///
/// Pure Data helper: validates strictly and throws
/// [UnexpectedResponseFailure] for any missing, mistyped or out-of-contract
/// field. The session identifier must be a textual UUID and the deadline a
/// strict ISO-8601 UTC instant.
abstract final class SessionIdentityMapper {
  static SessionIdentity toIdentity(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (decoded is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }

    final user = AuthUserParser.parse(decoded['user']);

    final sessionId = decoded['sessionId'];
    if (sessionId is! String || !TextualUuid.isValid(sessionId)) {
      throw const UnexpectedResponseFailure();
    }

    final expiresAt = decoded['expiresAt'];
    if (expiresAt is! String) {
      throw const UnexpectedResponseFailure();
    }
    final instant = UtcInstantParser.parse(expiresAt);
    if (instant == null) {
      throw const UnexpectedResponseFailure();
    }

    return SessionIdentity(
      user: user,
      sessionId: sessionId.toLowerCase(),
      expiresAt: instant,
    );
  }
}
