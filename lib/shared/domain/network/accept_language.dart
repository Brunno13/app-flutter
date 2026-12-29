/// Default language tag expected by API Quarkus `v1.9.1` (AQK-30) when
/// `Accept-Language` is omitted, invalid, or unsupported.
const String defaultAcceptLanguage = 'en';

/// Strict BCP 47 single-tag pattern (no whitespace, control chars, CRLF, or
/// quality lists).
final RegExp _bcp47TagPattern = RegExp(
  r'^[A-Za-z]{2,3}(?:-[A-Za-z0-9]{2,8}){0,3}$',
);
final RegExp _languageRangePartPattern = RegExp(
  r'^(?:\*|[A-Za-z]{2,3}(?:-[A-Za-z0-9]{2,8}){0,3})'
  r'(?:;[ \t]*[qQ]=(?:0(?:\.\d{1,3})?|1(?:\.0{1,3})?))?$',
);
const int _maxTagLength = 35;
const int _maxHeaderLength = 128;

/// Validates a single HTTP `Accept-Language` tag.
///
/// Returns the trimmed tag when safe, or `null` when missing or malformed.
String? sanitizeAcceptLanguage(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.length > _maxTagLength) return null;
  if (!_bcp47TagPattern.hasMatch(trimmed)) return null;
  return trimmed;
}

/// Validates an explicit HTTP `Accept-Language` header value (single tag or
/// RFC 9110 comma-separated language-range list with optional `q=` weights).
///
/// Returns a normalized safe value, or `null` when missing, empty, oversized,
/// or containing control/CRLF or malformed entries.
String? sanitizeAcceptLanguageHeader(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.length > _maxHeaderLength) return null;
  if (trimmed.contains('\r') || trimmed.contains('\n')) return null;
  final parts = trimmed.split(',');
  final normalized = <String>[];
  for (final part in parts) {
    final candidate = part.trim();
    if (candidate.isEmpty || !_languageRangePartPattern.hasMatch(candidate)) {
      return null;
    }
    normalized.add(candidate);
  }
  return normalized.join(', ');
}

/// Resolves the sanitized active tag from [provider], falling back to
/// [defaultAcceptLanguage] when omitted or invalid.
String effectiveAcceptLanguage(String? Function()? provider) =>
    sanitizeAcceptLanguage(provider?.call()) ?? defaultAcceptLanguage;

/// Maps an app language code onto the API Quarkus `v1.9.1` canonical tag.
///
/// Portuguese (`pt` and regional variants) maps to `pt-BR`; English and any
/// unsupported language fall back to `en`.
String resolveApiLanguageTag(String? languageCode) {
  if (languageCode != null && languageCode.trim().toLowerCase() == 'pt') {
    return 'pt-BR';
  }
  return defaultAcceptLanguage;
}

/// Application-scoped holder for the active HTTP `Accept-Language` tag.
///
/// Pure Dart so `shared/` remains independent of `app/` and `features/`
/// (`ARCH002`). The composition root updates this holder at startup and on
/// OS locale changes, and `DioHttpTransport` reads it per request.
class AppLanguage {
  AppLanguage([String? initialTag]) : _tag = _normalize(initialTag);

  String _tag;

  /// Current validated `Accept-Language` tag (`en` or `pt-BR`).
  String get tag => _tag;

  /// Updates [tag] after strict sanitization.
  ///
  /// Returns `true` only when the effective tag changed.
  bool update(String? nextTag) {
    final normalized = _normalize(nextTag);
    if (normalized == _tag) return false;
    _tag = normalized;
    return true;
  }

  static String _normalize(String? raw) =>
      sanitizeAcceptLanguage(raw) ?? defaultAcceptLanguage;
}
