/// Domain failures for active session management and password changes.
///
/// Pure Dart sealed hierarchy: Data adapters map HTTP and transport errors
/// here without leaking raw server messages, tokens or passwords.
sealed class SecurityFailure implements Exception {
  const SecurityFailure();
}

enum PasswordPolicyIssue { empty, tooShort, tooLong, sameAsCurrent }

final class InvalidPasswordFailure extends SecurityFailure {
  const InvalidPasswordFailure(this.issue);
  final PasswordPolicyIssue issue;
}

final class IncorrectCurrentPasswordFailure extends SecurityFailure {
  const IncorrectCurrentPasswordFailure();
}

final class PasswordRateLimitedFailure extends SecurityFailure {
  const PasswordRateLimitedFailure({this.retryAfter});
  final Duration? retryAfter;
}

final class InvalidSessionIdFailure extends SecurityFailure {
  const InvalidSessionIdFailure();
}

final class SessionRevokedFailure extends SecurityFailure {
  const SessionRevokedFailure();
}

final class SessionRenewedRetryFailure extends SecurityFailure {
  const SessionRenewedRetryFailure();
}

final class InvalidRequestFailure extends SecurityFailure {
  const InvalidRequestFailure();
}

final class ConnectionFailedFailure extends SecurityFailure {
  const ConnectionFailedFailure();
}

final class TimedOutFailure extends SecurityFailure {
  const TimedOutFailure();
}

final class CancelledFailure extends SecurityFailure {
  const CancelledFailure();
}

final class ServiceUnavailableFailure extends SecurityFailure {
  const ServiceUnavailableFailure();
}

final class UnexpectedResponseFailure extends SecurityFailure {
  const UnexpectedResponseFailure();
}
