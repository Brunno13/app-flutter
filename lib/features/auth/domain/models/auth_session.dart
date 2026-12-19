import 'auth_user.dart';

/// Local authentication session without secrets: who is signed in and the
/// validity window reported by the server.
///
/// Pure Dart. The access credential never reaches this model or any
/// consumer of the repository contract; the Data adapter owns it. Both
/// timestamps are normalized to UTC in the constructor so equality and
/// ordering never depend on the caller's timezone representation.
class AuthSession {
  AuthSession({
    required this.user,
    required DateTime issuedAt,
    required DateTime expiresAt,
  }) : issuedAt = issuedAt.toUtc(),
       expiresAt = expiresAt.toUtc();

  final AuthUser user;

  /// Conservative lower bound for issuance, normalized to UTC.
  final DateTime issuedAt;

  /// Moment the issued credential stops being valid, normalized to UTC.
  final DateTime expiresAt;

  /// Whether [now] falls strictly inside the validity window.
  bool isActiveAt(DateTime now) =>
      !now.isBefore(issuedAt) && now.isBefore(expiresAt);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AuthSession &&
            other.user == user &&
            other.issuedAt == issuedAt &&
            other.expiresAt == expiresAt);
  }

  @override
  int get hashCode => Object.hash(user, issuedAt, expiresAt);

  @override
  String toString() => 'AuthSession(expiresAt: $expiresAt)';
}
