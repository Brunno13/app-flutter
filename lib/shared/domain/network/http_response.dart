import 'dart:convert';

/// A successful (2xx) HTTP response, independent of any HTTP client.
///
/// The body stays as raw bytes because decoding belongs to the caller that
/// knows the API contract. [toString] exposes only the status and the body
/// size, so responses never leak content through logs.
class HttpResponse {
  const HttpResponse({
    required this.statusCode,
    required this.headers,
    required this.bodyBytes,
  });

  /// Status code reported by the server; always a 2xx success.
  final int statusCode;

  /// Response headers, keyed by their reported names.
  final Map<String, List<String>> headers;

  /// Raw response body.
  final List<int> bodyBytes;

  /// First value of [name], matched case-insensitively, or `null`.
  String? header(String name) {
    final target = name.toLowerCase();
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  /// Decodes [bodyBytes] as UTF-8.
  ///
  /// Throws [FormatException] when the body is not valid UTF-8.
  String bodyUtf8() => utf8.decode(bodyBytes);

  @override
  String toString() =>
      'HttpResponse(statusCode: $statusCode, bodyBytes: ${bodyBytes.length})';
}
