/// Authentication failures exposed to callers without server details.
///
/// The hierarchy is sealed so callers must handle every case. Server
/// messages, raw headers and response bodies never travel through these
/// types; the UI is oriented by the failure kind alone.
sealed class AuthFailure implements Exception {
  const AuthFailure();
}

/// The server rejected the credentials (HTTP 401).
final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure();

  @override
  String toString() => 'InvalidCredentialsFailure';
}

/// The request was malformed (HTTP 400), including empty credentials
/// rejected locally before reaching the server.
final class InvalidRequestFailure extends AuthFailure {
  const InvalidRequestFailure();

  @override
  String toString() => 'InvalidRequestFailure';
}

/// The server reported missing permissions (HTTP 403).
final class PermissionDeniedFailure extends AuthFailure {
  const PermissionDeniedFailure();

  @override
  String toString() => 'PermissionDeniedFailure';
}

/// The server rate-limited the login attempts (HTTP 429).
final class RateLimitedFailure extends AuthFailure {
  const RateLimitedFailure(this.retryAfter);

  /// Valid Retry-After duration when the server reported one, else null.
  final Duration? retryAfter;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is RateLimitedFailure && other.retryAfter == retryAfter);
  }

  @override
  int get hashCode => Object.hash(RateLimitedFailure, retryAfter);

  @override
  String toString() => retryAfter == null
      ? 'RateLimitedFailure'
      : 'RateLimitedFailure(retryAfter: $retryAfter)';
}

/// The server failed to process the login (HTTP 5xx).
final class ServiceUnavailableFailure extends AuthFailure {
  const ServiceUnavailableFailure();

  @override
  String toString() => 'ServiceUnavailableFailure';
}

/// The server could not be reached: no connectivity, refused connection,
/// DNS failure or TLS verification failure. Transport security is never
/// downgraded, so certificate failures land here.
final class ConnectionFailedFailure extends AuthFailure {
  const ConnectionFailedFailure();

  @override
  String toString() => 'ConnectionFailedFailure';
}

/// The secure storage could not hold the session record. A session never
/// becomes current without a persisted record, so a failed write rejects
/// the login; a failed read keeps the identity unconfirmed.
final class SecureStorageFailure extends AuthFailure {
  const SecureStorageFailure();

  @override
  String toString() => 'SecureStorageFailure';
}

/// The request exceeded its time budget.
final class TimedOutFailure extends AuthFailure {
  const TimedOutFailure();

  @override
  String toString() => 'TimedOutFailure';
}

/// The request was cancelled, including a login response that arrived
/// after the session was closed locally.
final class CancelledFailure extends AuthFailure {
  const CancelledFailure();

  @override
  String toString() => 'CancelledFailure';
}

/// Any other outcome: a malformed payload, an unexpected status or an
/// unknown transport failure. No underlying details are carried.
final class UnexpectedResponseFailure extends AuthFailure {
  const UnexpectedResponseFailure();

  @override
  String toString() => 'UnexpectedResponseFailure';
}
