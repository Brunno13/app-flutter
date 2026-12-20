/// Transport-level failures exposed to callers without client, URL, header
/// or body details.
///
/// The hierarchy is sealed so callers must handle every case. Data adapters
/// map the errors of their technology onto these types and never carry raw
/// diagnostics through them.
sealed class NetworkFailure implements Exception {
  const NetworkFailure();
}

/// The request exceeded its time budget (connection, send or receive).
final class TimeoutFailure extends NetworkFailure {
  const TimeoutFailure();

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
  const UnavailableFailure();

  @override
  String toString() => 'UnavailableFailure';
}

/// The server answered with a non-2xx status.
final class HttpFailure extends NetworkFailure {
  const HttpFailure(this.statusCode, {this.retryAfter});

  /// Status code reported by the server.
  final int statusCode;

  /// Valid Retry-After duration when the server reported one in plain
  /// seconds, otherwise `null`. Raw headers never travel through this type.
  final Duration? retryAfter;

  bool get isClientError => statusCode >= 400 && statusCode < 500;

  bool get isServerError => statusCode >= 500;

  @override
  String toString() => retryAfter == null
      ? 'HttpFailure(statusCode: $statusCode)'
      : 'HttpFailure(statusCode: $statusCode, retryAfter: $retryAfter)';
}

/// Any other transport failure. Carries no underlying error details so no
/// URL, header or body can leak through logs or crash reporters.
final class UnknownFailure extends NetworkFailure {
  const UnknownFailure();

  @override
  String toString() => 'UnknownFailure';
}
