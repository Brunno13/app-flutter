/// Typed failures produced by the Home summary feed (AQK-28).
sealed class HomeFailure implements Exception {
  const HomeFailure();
}

/// Session is missing, expired after renewal, or explicitly revoked (`401`).
final class HomeUnauthorizedFailure extends HomeFailure {
  const HomeUnauthorizedFailure();
}

/// Feature or parent group is disabled (`403 FEATURE_DISABLED`).
final class HomeFeatureDisabledFailure extends HomeFailure {
  const HomeFeatureDisabledFailure();
}

/// User lost permission to the feature (`403 FEATURE_ACCESS_DENIED`).
final class HomeFeatureAccessDeniedFailure extends HomeFailure {
  const HomeFeatureAccessDeniedFailure();
}

/// Feature is not configured to appear on Home (`404`, `showOnHome=false`).
final class HomeNotFoundFailure extends HomeFailure {
  const HomeNotFoundFailure();
}

/// Global rate limit reached (`429 RATE_LIMIT_EXCEEDED`).
final class HomeRateLimitedFailure extends HomeFailure {
  const HomeRateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;
}

/// Server unreachable, DNS/TLS error, or `5xx` service failure.
final class HomeUnavailableFailure extends HomeFailure {
  const HomeUnavailableFailure();
}

/// Request exceeded its time budget.
final class HomeTimedOutFailure extends HomeFailure {
  const HomeTimedOutFailure();
}

/// Request cancelled by caller or session boundary.
final class HomeCancelledFailure extends HomeFailure {
  const HomeCancelledFailure();
}

/// Malformed payload or unexpected transport response.
final class HomeUnexpectedFailure extends HomeFailure {
  const HomeUnexpectedFailure();
}
