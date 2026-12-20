import 'auth_user.dart';

/// Local authentication session without secrets: who is signed in, the
/// validity window of the access credential and the server-issued session
/// deadlines.
///
/// Pure Dart. The access and refresh credentials never reach this model or
/// any consumer of the repository contract; the Data adapter owns them and
/// keeps them only in secure storage. The three deadlines stay separate:
/// [expiresAt] is the local access bound computed from the start of the
/// request, [refreshExpiresAt] is the server's effective renewal deadline
/// (idle or absolute, whichever is earlier) and [sessionExpiresAt] is the
/// absolute session deadline, fixed across rotations. All timestamps are
/// normalized to UTC in the constructor so equality and ordering never
/// depend on the caller's timezone representation.
class AuthSession {
  AuthSession({
    required this.user,
    required DateTime issuedAt,
    required DateTime expiresAt,
    required DateTime refreshExpiresAt,
    required DateTime sessionExpiresAt,
    this.sessionId,
  }) : issuedAt = issuedAt.toUtc(),
       expiresAt = expiresAt.toUtc(),
       refreshExpiresAt = refreshExpiresAt.toUtc(),
       sessionExpiresAt = sessionExpiresAt.toUtc();

  final AuthUser user;

  /// Conservative lower bound for issuance, normalized to UTC.
  final DateTime issuedAt;

  /// Moment the issued access credential stops being valid, normalized to
  /// UTC. Expiring ends the local access, not necessarily the session.
  final DateTime expiresAt;

  /// Server-issued effective renewal deadline, normalized to UTC: the
  /// earlier of idle inactivity and the absolute limit. Renewal is
  /// eligible strictly before it.
  final DateTime refreshExpiresAt;

  /// Server-issued absolute session deadline, fixed across rotations and
  /// normalized to UTC. The session never outlives it.
  final DateTime sessionExpiresAt;

  /// Identifier of the server-side session, obtained from an authenticated
  /// identity response; `null` until the server confirms it. Distinct from
  /// [AuthUser.id] and never printed.
  final String? sessionId;

  /// Whether [now] falls strictly inside the access validity window.
  bool isActiveAt(DateTime now) =>
      !now.isBefore(issuedAt) &&
      now.isBefore(expiresAt) &&
      now.isBefore(sessionExpiresAt);

  /// Whether the session may still be renewed at [now]: strictly before
  /// both the effective renewal deadline and the absolute session deadline.
  bool isRenewableAt(DateTime now) =>
      now.isBefore(refreshExpiresAt) && now.isBefore(sessionExpiresAt);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AuthSession &&
            other.user == user &&
            other.issuedAt == issuedAt &&
            other.expiresAt == expiresAt &&
            other.refreshExpiresAt == refreshExpiresAt &&
            other.sessionExpiresAt == sessionExpiresAt &&
            other.sessionId == sessionId);
  }

  @override
  int get hashCode => Object.hash(
    user,
    issuedAt,
    expiresAt,
    refreshExpiresAt,
    sessionExpiresAt,
    sessionId,
  );

  @override
  String toString() => 'AuthSession(expiresAt: $expiresAt)';
}
