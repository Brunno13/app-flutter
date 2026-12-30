import 'cancellation_token.dart';

/// HTTP verbs understood by the transport port.
enum HttpMethod { get, post, put, patch, delete }

/// A transport-level request described in Domain terms.
///
/// Pure Dart: it carries no client, URL or response details. [path] is
/// resolved against the transport's configured base URL; absolute URLs,
/// credentials, query strings and fragments are rejected so a request cannot
/// bypass the configured endpoint. [toString] omits the path, body and
/// values of headers and query parameters.
class HttpRequest {
  factory HttpRequest({
    required HttpMethod method,
    required String path,
    Map<String, String> queryParameters = const {},
    Map<String, String> headers = const {},
    String? body,
    List<int>? bodyBytes,
    Duration? timeout,
    CancellationToken? cancelToken,
    bool bypassPendingSync = false,
    String? syncModuleId,
  }) {
    _validatePath(path);
    if (timeout != null && timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout', 'must be positive');
    }
    if (body != null && bodyBytes != null) {
      throw ArgumentError('body and bodyBytes are mutually exclusive');
    }
    return HttpRequest._(
      method: method,
      path: path,
      queryParameters: Map.unmodifiable(queryParameters),
      headers: Map.unmodifiable(headers),
      body: body,
      bodyBytes: bodyBytes,
      timeout: timeout,
      cancelToken: cancelToken,
      bypassPendingSync: bypassPendingSync,
      syncModuleId: syncModuleId,
    );
  }

  HttpRequest._({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.headers,
    required this.body,
    required this.bodyBytes,
    required this.timeout,
    required this.cancelToken,
    required this.bypassPendingSync,
    required this.syncModuleId,
  });

  final HttpMethod method;

  /// Path relative to the base URL, always starting with `/`.
  final String path;

  final Map<String, String> queryParameters;

  final Map<String, String> headers;

  /// Pre-serialized body, encoded as UTF-8 by the transport adapter.
  final String? body;

  /// Pre-serialized binary body, sent as raw bytes by the transport
  /// adapter; mutually exclusive with [body]. Callers carry their own
  /// `Content-Type` header (for example multipart form data) because the
  /// adapter only defaults text bodies to JSON.
  final List<int>? bodyBytes;

  /// Time budget for this request; the transport default applies when null.
  final Duration? timeout;

  /// Cooperative cancellation; the request is aborted once cancelled.
  final CancellationToken? cancelToken;

  /// Skips the centralized pending-sync pre-request hook when `true`.
  /// Used by infrastructure probes and strictly online security endpoints.
  final bool bypassPendingSync;

  /// Optional sync module identifier owning this request. Under the hybrid
  /// failure policy, an isolated failure in this module blocks only requests
  /// tagged with the same [syncModuleId].
  final String? syncModuleId;

  @override
  String toString() =>
      'HttpRequest(${method.name}, '
      'query: ${_redacted(queryParameters)}, '
      'headers: ${_redacted(headers)})';

  static void _validatePath(String path) {
    ArgumentError failure(String reason) => ArgumentError(reason, 'path');
    if (path.isEmpty) throw failure('must not be empty');
    if (!path.startsWith('/')) {
      throw failure('must be relative to the base URL');
    }
    if (path.startsWith('//')) {
      throw failure('must not carry an authority');
    }
    if (path.contains('://')) {
      throw failure('must not carry a scheme');
    }
    // Reject dot segments before URI normalization can remove the base
    // path. Do not let encoded separators or nested escapes hide a segment.
    if (path.contains(r'\') || _unsafeEscape.hasMatch(path)) {
      throw failure('must not contain ambiguous path separators or escapes');
    }
    for (final segment in path.split('/')) {
      final normalized = segment.replaceAll(_encodedDot, '.');
      if (normalized == '.' || normalized == '..') {
        throw failure('must not contain dot segments');
      }
    }
    if (path.contains('?') || path.contains('#')) {
      throw failure('must not carry query or fragment; use queryParameters');
    }
  }

  static final _encodedDot = RegExp('%2e', caseSensitive: false);
  static final _unsafeEscape = RegExp('%(?:2f|5c|25)', caseSensitive: false);

  static const String _hidden = '***';

  static Map<String, String> _redacted(Map<String, String> values) => {
    for (final key in values.keys) key: _hidden,
  };
}
