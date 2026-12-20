/// Parses the strict ISO-8601 UTC instants used by the session contract.
///
/// Accepts `YYYY-MM-DDTHH:MM:SS` with an optional 1-to-6 digit fraction
/// and a trailing `Z`, then validates the calendar components so an
/// out-of-range date cannot roll over into another month. Returns `null`
/// for anything else; callers decide how to reject it.
abstract final class UtcInstantParser {
  static final RegExp _pattern = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,6}))?Z$',
  );

  static DateTime? parse(String value) {
    final match = _pattern.firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    if (month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null || !parsed.isUtc) return null;
    // Reject rollover: the parsed components must match the written ones
    // (DateTime.parse silently normalizes invalid calendar dates).
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }
}
