/// Parses an HTTP `Retry-After` value reported in plain seconds.
///
/// The published API reports the value in seconds only. Absent headers,
/// duplicated values, empty entries, HTTP dates, decimals, negatives and
/// values above [maxSeconds] are all reported as `null`, so callers treat
/// the wait as unknown instead of guessing. Raw headers never leave the
/// Data layer.
Duration? parseRetryAfter(List<String>? values, {int maxSeconds = 3600}) {
  if (values == null || values.length != 1) return null;
  final trimmed = values.single.trim();
  if (!RegExp(r'^[0-9]+$').hasMatch(trimmed)) return null;
  final seconds = int.tryParse(trimmed);
  if (seconds == null || seconds < 0 || seconds > maxSeconds) return null;
  return Duration(seconds: seconds);
}
