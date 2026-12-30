/// Typed domain failures surfaced by the Synchronization Center.
///
/// Pure Dart: never carries URLs, headers, raw bodies or server messages.
sealed class SyncFailure implements Exception {
  const SyncFailure();
}

/// The active session is no longer valid or was explicitly revoked.
final class SyncUnauthorizedFailure extends SyncFailure {
  const SyncUnauthorizedFailure({this.sessionRevoked = false});

  final bool sessionRevoked;

  @override
  bool operator ==(Object other) =>
      other is SyncUnauthorizedFailure &&
      other.sessionRevoked == sessionRevoked;

  @override
  int get hashCode => Object.hash(SyncUnauthorizedFailure, sessionRevoked);
}

/// The backend API could not be reached before transmitting the request.
final class SyncOfflineFailure extends SyncFailure {
  const SyncOfflineFailure();
}

/// A synchronization request exceeded its time budget.
final class SyncTimedOutFailure extends SyncFailure {
  const SyncTimedOutFailure({this.beforeSend = false});

  final bool beforeSend;

  @override
  bool operator ==(Object other) =>
      other is SyncTimedOutFailure && other.beforeSend == beforeSend;

  @override
  int get hashCode => Object.hash(SyncTimedOutFailure, beforeSend);
}

/// The server rejected the request due to rate limiting (`429`).
final class SyncRateLimitedFailure extends SyncFailure {
  const SyncRateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;

  @override
  bool operator ==(Object other) =>
      other is SyncRateLimitedFailure && other.retryAfter == retryAfter;

  @override
  int get hashCode => Object.hash(SyncRateLimitedFailure, retryAfter);
}

/// The server reported a conflict (`409`) that requires resolution or retry.
final class SyncConflictFailure extends SyncFailure {
  const SyncConflictFailure();
}

/// The server failed with a transient error (`5xx`).
final class SyncServerFailure extends SyncFailure {
  const SyncServerFailure();
}

/// The synchronization was cancelled or superseded by a session boundary.
final class SyncCancelledFailure extends SyncFailure {
  const SyncCancelledFailure();
}

/// Any other unexpected synchronization failure.
final class SyncUnexpectedFailure extends SyncFailure {
  const SyncUnexpectedFailure();
}
