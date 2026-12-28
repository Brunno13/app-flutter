/// Typed failures produced by the dynamic Menu feature (AQK-28).
sealed class MenuFailure implements Exception {
  const MenuFailure();
}

/// Session is missing, expired after renewal, or explicitly revoked (`401`).
final class MenuUnauthorizedFailure extends MenuFailure {
  const MenuUnauthorizedFailure();
}

/// Feature or parent group was disabled (`403 FEATURE_DISABLED`).
final class MenuFeatureDisabledFailure extends MenuFailure {
  const MenuFeatureDisabledFailure();
}

/// User lost permission to the feature (`403 FEATURE_ACCESS_DENIED`).
final class MenuFeatureAccessDeniedFailure extends MenuFailure {
  const MenuFeatureAccessDeniedFailure();
}

/// Global rate limit reached (`429 RATE_LIMIT_EXCEEDED`).
final class MenuRateLimitedFailure extends MenuFailure {
  const MenuRateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;
}

/// Server unreachable, DNS/TLS error, or `5xx` service failure.
final class MenuUnavailableFailure extends MenuFailure {
  const MenuUnavailableFailure();
}

/// Request exceeded its time budget.
final class MenuTimedOutFailure extends MenuFailure {
  const MenuTimedOutFailure();
}

/// Request cancelled by caller or session boundary.
final class MenuCancelledFailure extends MenuFailure {
  const MenuCancelledFailure();
}

/// Malformed payload or unexpected transport response.
final class MenuUnexpectedFailure extends MenuFailure {
  const MenuUnexpectedFailure();
}
