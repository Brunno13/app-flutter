/// Parses an ISO-8601 UTC timestamp string into a UTC [DateTime].
///
/// Returns `null` when [raw] is null, not a string, lacks an explicit UTC
/// offset (`Z` / `+00:00` / `-00:00`), or cannot be parsed.
DateTime? parseIsoUtcInstant(Object? raw) {
  if (raw is! String) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (!trimmed.endsWith('Z') &&
      !trimmed.endsWith('z') &&
      !trimmed.endsWith('+00:00') &&
      !trimmed.endsWith('-00:00')) {
    return null;
  }
  final parsed = DateTime.tryParse(trimmed);
  return parsed?.toUtc();
}
