/// Transport-level failures exposed to callers without client, URL, header
/// or body details.
///
/// The hierarchy is sealed so callers must handle every case. Data adapters
/// map the errors of their technology onto these types and never carry raw
/// diagnostics through them.
sealed class NetworkFailure implements Exception {
  const NetworkFailure();

  /// True when the failure occurred before any HTTP request bytes were
  /// transmitted to the server (offline, DNS failure, refused connection,
  /// TLS handshake failure, or connection timeout). Single-use tokens such
  /// as refresh tokens are guaranteed unconsumed in these cases.
  bool get isPreTransmission => false;
}

/// The request exceeded its time budget (connection, send or receive).
final class TimeoutFailure extends NetworkFailure {
  const TimeoutFailure({this.beforeSend = false});

  /// True only for connection-phase timeouts (`connectTimeout`), before
  /// the HTTP request payload was transmitted.
  final bool beforeSend;

  @override
  bool get isPreTransmission => beforeSend;

  @override
  String toString() => 'TimeoutFailure';
}

/// The request was cancelled through its cancellation token.
final class CancelledFailure extends NetworkFailure {
  const CancelledFailure();

  @override
  String toString() => 'CancelledFailure';
}

/// The server could not be reached: no connectivity, refused connection, DNS
/// failure, or a TLS verification failure. Transport security is never
/// downgraded, so certificate failures land here and callers fail closed.
final class UnavailableFailure extends NetworkFailure {
  const UnavailableFailure({this.beforeSend = false});

  /// Set only when the adapter can prove that it never sent the body.
  final bool beforeSend;

  @override
  bool get isPreTransmission => beforeSend;

  @override
  String toString() => 'UnavailableFailure';
}

/// The server answered with a non-2xx status.
final class HttpFailure extends NetworkFailure {
  const HttpFailure(this.statusCode, {this.retryAfter, this.errorCode});

  /// Standard machine-readable error code returned by API Quarkus `v1.6.0`
  /// when the session bound to an access JWT is no longer active.
  static const String sessionRevokedCode = 'SESSION_REVOKED';

  /// Standard error code returned by API Quarkus `v1.8.0` when a feature or
  /// its parent group is disabled or missing.
  static const String featureDisabledCode = 'FEATURE_DISABLED';

  /// Standard error code returned by API Quarkus `v1.8.0` when the user lacks
  /// permission to access a restricted feature.
  static const String featureAccessDeniedCode = 'FEATURE_ACCESS_DENIED';

  /// Standard error code returned by API Quarkus `v1.8.0` when the global
  /// rate limit is exceeded.
  static const String rateLimitExceededCode = 'RATE_LIMIT_EXCEEDED';

  /// Status code reported by the server.
  final int statusCode;

  /// Valid Retry-After duration when the server reported one in plain
  /// seconds, otherwise `null`. Raw headers never travel through this type.
  final Duration? retryAfter;

  /// Validated machine-readable error code (uppercase ASCII token only),
  /// never raw server messages or diagnostic details.
  final String? errorCode;

  /// True when the server explicitly reported that the active session was
  /// revoked or is no longer active (`401` + `code: "SESSION_REVOKED"`).
  bool get isSessionRevoked =>
      statusCode == 401 && errorCode == sessionRevokedCode;

  /// True when the server reported that the feature or its parent group is
  /// disabled (`403` + `code: "FEATURE_DISABLED"`).
  bool get isFeatureDisabled =>
      statusCode == 403 && errorCode == featureDisabledCode;

  /// True when the server reported that the user does not have access to the
  /// feature (`403` + `code: "FEATURE_ACCESS_DENIED"`).
  bool get isFeatureAccessDenied =>
      statusCode == 403 && errorCode == featureAccessDeniedCode;

  /// True when the server reported that the global rate limit was exceeded
  /// (`429` + `code: "RATE_LIMIT_EXCEEDED"`).
  bool get isRateLimitExceeded =>
      statusCode == 429 && errorCode == rateLimitExceededCode;

  bool get isClientError => statusCode >= 400 && statusCode < 500;

  bool get isServerError => statusCode >= 500;

  @override
  String toString() {
    final parts = <String>['statusCode: $statusCode'];
    if (isSessionRevoked) {
      parts.add('errorCode: $sessionRevokedCode');
    } else if (isFeatureDisabled) {
      parts.add('errorCode: $featureDisabledCode');
    } else if (isFeatureAccessDenied) {
      parts.add('errorCode: $featureAccessDeniedCode');
    } else if (isRateLimitExceeded) {
      parts.add('errorCode: $rateLimitExceededCode');
    }
    if (retryAfter != null) {
      parts.add('retryAfter: $retryAfter');
    }
    return 'HttpFailure(${parts.join(', ')})';
  }
}

/// Any other transport failure. Carries no underlying error details so no
/// URL, header or body can leak through logs or crash reporters.
final class UnknownFailure extends NetworkFailure {
  const UnknownFailure();

  @override
  String toString() => 'UnknownFailure';
}
