import 'dart:convert';

import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_session.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';

import '../mappers/auth_user_parser.dart';
import '../mappers/textual_uuid.dart';
import '../mappers/utc_instant_parser.dart';

/// The persisted authentication record: the credential pair, the three
/// session deadlines and the identity needed to check a restoration.
///
/// Data-layer only. This type never crosses the repository contract: the
/// domain publishes [AuthSession] (no secrets) while the record lives
/// behind [SecureStorage] — one coherent record per environment and base
/// URL, under a single key so the tokens are always serialized together.
/// [toString] redacts every secret and personal identifier.
class AuthSessionRecord {
  AuthSessionRecord({
    required this.user,
    required this.sessionId,
    required this.accessToken,
    required this.refreshToken,
    required this.accessIssuedAt,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
    required this.sessionExpiresAt,
  });

  final AuthUser user;

  /// Confirmed server-side session identifier, or `null` until an
  /// authenticated identity response provides it.
  final String? sessionId;

  final String accessToken;
  final String refreshToken;

  /// Conservative lower bound of the access issuance (request start).
  final DateTime accessIssuedAt;

  /// Local access bound: request start plus the reported lifetime.
  final DateTime accessExpiresAt;

  /// Server-issued effective renewal deadline.
  final DateTime refreshExpiresAt;

  /// Server-issued absolute session deadline, fixed across rotations.
  final DateTime sessionExpiresAt;

  /// All timestamps are UTC-normalized at mapping time; the access window
  /// check stays strictly inside it.
  bool accessActiveAt(DateTime now) =>
      !now.isBefore(accessIssuedAt) &&
      now.isBefore(accessExpiresAt) &&
      now.isBefore(sessionExpiresAt);

  /// Whether the renewal window is still open: strictly before both the
  /// effective renewal deadline and the absolute session deadline.
  bool isRenewableAt(DateTime now) =>
      now.isBefore(refreshExpiresAt) && now.isBefore(sessionExpiresAt);

  /// The domain view published through the repository contract.
  AuthSession toSession() => AuthSession(
    user: user,
    issuedAt: accessIssuedAt,
    expiresAt: accessExpiresAt,
    refreshExpiresAt: refreshExpiresAt,
    sessionExpiresAt: sessionExpiresAt,
    sessionId: sessionId,
  );

  /// The same record carrying a confirmed session identifier.
  AuthSessionRecord withSessionId(String? value, {AuthUser? confirmedUser}) =>
      AuthSessionRecord(
        user: confirmedUser ?? user,
        sessionId: value,
        accessToken: accessToken,
        refreshToken: refreshToken,
        accessIssuedAt: accessIssuedAt,
        accessExpiresAt: accessExpiresAt,
        refreshExpiresAt: refreshExpiresAt,
        sessionExpiresAt: sessionExpiresAt,
      );

  static const int _formatVersion = 1;

  /// Serializes the record for secure storage. Dates keep millisecond
  /// precision in the strict UTC format the contract uses.
  String encode() => jsonEncode({
    'version': _formatVersion,
    'user': {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'roles': user.roles,
    },
    'sessionId': sessionId,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'accessIssuedAt': accessIssuedAt.toIso8601String(),
    'accessExpiresAt': accessExpiresAt.toIso8601String(),
    'refreshExpiresAt': refreshExpiresAt.toIso8601String(),
    'sessionExpiresAt': sessionExpiresAt.toIso8601String(),
  });

  /// Deserializes strictly; returns `null` for any corruption — a value
  /// recovered from the device is never trusted without validation. Any
  /// decoding problem yields `null`; this method never throws.
  static AuthSessionRecord? tryDecode(String value) {
    try {
      final Object? decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['version'] != _formatVersion) return null;

      final AuthUser user;
      try {
        user = AuthUserParser.parse(decoded['user']);
      } on UnexpectedResponseFailure {
        return null;
      }

      final sessionId = decoded['sessionId'];
      if (sessionId != null &&
          (sessionId is! String || !TextualUuid.isValid(sessionId))) {
        return null;
      }

      final accessToken = decoded['accessToken'];
      if (accessToken is! String || accessToken.trim().isEmpty) return null;
      final refreshToken = decoded['refreshToken'];
      if (refreshToken is! String ||
          refreshToken.length < 32 ||
          refreshToken.length > 128 ||
          !refreshToken.contains(RegExp(r'\S'))) {
        return null;
      }

      final accessIssuedAt = _instant(decoded['accessIssuedAt']);
      final accessExpiresAt = _instant(decoded['accessExpiresAt']);
      final refreshExpiresAt = _instant(decoded['refreshExpiresAt']);
      final sessionExpiresAt = _instant(decoded['sessionExpiresAt']);
      if (accessIssuedAt == null ||
          accessExpiresAt == null ||
          refreshExpiresAt == null ||
          sessionExpiresAt == null) {
        return null;
      }
      // The same invariants the mapping enforces: the access window is
      // ordered and the renewal deadline never outlives the session.
      if (!accessExpiresAt.isAfter(accessIssuedAt) ||
          accessExpiresAt.difference(accessIssuedAt) >
              const Duration(hours: 1)) {
        return null;
      }
      if (refreshExpiresAt.isAfter(sessionExpiresAt)) return null;

      return AuthSessionRecord(
        user: user,
        sessionId: sessionId as String?,
        accessToken: accessToken,
        refreshToken: refreshToken,
        accessIssuedAt: accessIssuedAt,
        accessExpiresAt: accessExpiresAt,
        refreshExpiresAt: refreshExpiresAt,
        sessionExpiresAt: sessionExpiresAt,
      );
    } on Object {
      return null;
    }
  }

  static DateTime? _instant(Object? value) =>
      value is String ? UtcInstantParser.parse(value) : null;

  @override
  String toString() => 'AuthSessionRecord(sessionExpiresAt: $sessionExpiresAt)';
}
