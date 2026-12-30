import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter/shared/data/network/device_user_agent.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:app_flutter/shared/domain/network/session_request_scope.dart';
import 'package:dio/dio.dart';

import 'dio_failure_mapper.dart';

/// Hook executed before dispatching a protected request so pending local
/// synchronization runs automatically by default across features.
typedef BeforeRequestHook = Future<void> Function(HttpRequest request);

/// Session identity paired with its current Bearer credential so
/// [DioHttpTransport] can refresh a stale `Authorization` header if
/// [BeforeRequestHook] rotated the session, or fail closed if the session
/// ended or switched accounts.
class TransportAuthSnapshot {
  const TransportAuthSnapshot({
    required this.userId,
    required this.sessionId,
    required this.accessToken,
  });

  final String userId;
  final String? sessionId;
  final String accessToken;

  @override
  String toString() => 'TransportAuthSnapshot(redacted)';
}

/// Dio-backed [HttpTransport].
///
/// Dio stays inside this adapter: the port exposes pure-Dart contracts and
/// every failure leaves as a [NetworkFailure] without URLs, headers or
/// bodies. The base URL is pinned at construction and requests carry relative
/// paths only, so a request cannot redirect the client to another endpoint.
/// HTTPS is required except for loopback development endpoints, credentials
/// in the URL are rejected, and TLS verification is never disabled.
class DioHttpTransport implements HttpTransport {
  /// Creates a transport pinned to [baseUrl] with a default per-phase
  /// [timeout] budget applied to send and receive, and a bounded
  /// [connectTimeout] (defaulting to at most 10 seconds) so unreachable hosts
  /// fail promptly when offline or without VPN.
  factory DioHttpTransport({
    required Uri baseUrl,
    Duration timeout = const Duration(seconds: 30),
    Duration? connectTimeout,
    String? userAgent,
    String? Function()? resolveAcceptLanguage,
    Future<void> Function(String? bearerToken)? onSessionRevoked,
    BeforeRequestHook? onBeforeRequest,
    TransportAuthSnapshot? Function()? resolveAuthSnapshot,
    void Function()? onServerReachable,
    void Function()? onServerUnreachable,
  }) {
    _validateBaseUrl(baseUrl);
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout', 'must be positive');
    }
    if (connectTimeout != null && connectTimeout <= Duration.zero) {
      throw ArgumentError.value(
        connectTimeout,
        'connectTimeout',
        'must be positive',
      );
    }
    final defaultConnectTimeout =
        connectTimeout ??
        (timeout < const Duration(seconds: 10)
            ? timeout
            : const Duration(seconds: 10));
    final normalized = baseUrl.toString();
    final withoutTrailingSlash = normalized.endsWith('/')
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
    final defaultHeaders = <String, dynamic>{};
    if (userAgent != null && userAgent.trim().isNotEmpty) {
      defaultHeaders['User-Agent'] = DeviceUserAgent.sanitize(userAgent);
    }
    return DioHttpTransport._(
      Dio(
        BaseOptions(
          baseUrl: withoutTrailingSlash,
          headers: defaultHeaders,
          // Surface 3xx as HttpFailure before another destination is contacted.
          followRedirects: false,
          responseType: ResponseType.bytes,
          connectTimeout: defaultConnectTimeout,
          sendTimeout: timeout,
          receiveTimeout: timeout,
        ),
      ),
      resolveAcceptLanguage: resolveAcceptLanguage,
      onSessionRevoked: onSessionRevoked,
      onBeforeRequest: onBeforeRequest,
      resolveAuthSnapshot: resolveAuthSnapshot,
      onServerReachable: onServerReachable,
      onServerUnreachable: onServerUnreachable,
    );
  }

  DioHttpTransport._(
    this._dio, {
    this._resolveAcceptLanguage,
    this._onSessionRevoked,
    this._onBeforeRequest,
    this._resolveAuthSnapshot,
    this._onServerReachable,
    this._onServerUnreachable,
  });

  final Dio _dio;
  final String? Function()? _resolveAcceptLanguage;
  final Future<void> Function(String? bearerToken)? _onSessionRevoked;
  final BeforeRequestHook? _onBeforeRequest;
  final TransportAuthSnapshot? Function()? _resolveAuthSnapshot;
  final void Function()? _onServerReachable;
  final void Function()? _onServerUnreachable;
  Future<void>? _revocationInFlight;
  String? _revocationInFlightToken;
  bool _disposed = false;

  static const Set<String> _loopbackHosts = {'localhost', '127.0.0.1', '::1'};

  /// Routes that must never trigger the global revocation hook (public
  /// endpoints and logout itself to prevent loops).
  static const Set<String> _revocationExcludedPaths = {
    '/auth/login',
    '/auth/refresh',
    '/auth/logout',
    '/status',
  };

  /// Infrastructure routes excluded from automatic pending-sync execution
  /// before dispatching requests (prevents deadlocks during auth/refresh,
  /// logout with unsynced changes, and health/status probes).
  static const Set<String> _pendingSyncExcludedPaths = {
    '/auth/login',
    '/auth/refresh',
    '/auth/session',
    '/auth/logout',
    '/status',
  };

  static void _validateBaseUrl(Uri baseUrl) {
    final scheme = baseUrl.scheme;
    final loopbackHttp =
        scheme == 'http' && _loopbackHosts.contains(baseUrl.host);
    if ((scheme != 'https' && !loopbackHttp) ||
        baseUrl.host.isEmpty ||
        baseUrl.userInfo.isNotEmpty ||
        baseUrl.hasQuery ||
        baseUrl.hasFragment) {
      // The message omits the address, mirroring AppConfig's redaction.
      throw StateError(
        'Invalid network base URL: HTTPS is required except for loopback '
        'development endpoints, without credentials, query or fragment.',
      );
    }
  }

  @override
  Future<HttpResponse> send(HttpRequest request) async {
    if (_disposed) {
      throw StateError('DioHttpTransport was disposed.');
    }
    final scope = SessionRequestScope.current;
    scope?.checkCurrent();
    final token = request.cancelToken;
    if (token != null && token.isCancelled) {
      throw const CancelledFailure();
    }

    var requestHeaders = request.headers;
    final beforeRequest = _onBeforeRequest;
    if (beforeRequest != null &&
        !request.bypassPendingSync &&
        !_isExcludedFromPendingSyncHook(request.path)) {
      final initialBearer = _extractBearerToken(requestHeaders);
      final beforeAuth = initialBearer == null
          ? null
          : _resolveAuthSnapshot?.call();
      await _awaitBeforeRequest(beforeRequest, request, token);
      if (_disposed) {
        throw StateError('DioHttpTransport was disposed.');
      }
      if (token != null && token.isCancelled) {
        throw const CancelledFailure();
      }
      if (initialBearer != null &&
          beforeAuth != null &&
          beforeAuth.accessToken == initialBearer) {
        final afterAuth = _resolveAuthSnapshot?.call();
        if (afterAuth == null ||
            afterAuth.userId != beforeAuth.userId ||
            afterAuth.sessionId != beforeAuth.sessionId) {
          throw const CancelledFailure();
        }
        if (afterAuth.accessToken != initialBearer) {
          requestHeaders = _replaceBearerHeader(
            requestHeaders,
            afterAuth.accessToken,
          );
        }
      }
    }

    scope?.checkCurrent();
    final isStatusProbe = _normalizePath(request.path) == '/status';
    final scopeToken = scope?.cancellationToken;
    final cancelToken = token == null && scopeToken == null
        ? null
        : CancelToken();
    final requestSubscription = token?.onCancel(cancelToken!.cancel);
    final scopeSubscription = identical(token, scopeToken)
        ? null
        : scopeToken?.onCancel(cancelToken!.cancel);

    try {
      final bodyBytes = request.bodyBytes;
      final headers = _headersFor(requestHeaders);
      final response = await _dio.request<List<int>>(
        request.path,
        // Dio only bypasses its text transformer for Uint8List; a plain
        // List<int> would be sent as its toString(). Binary upload bodies
        // must therefore cross the boundary as Uint8List. Avoid copying
        // when the caller already provided a Uint8List.
        data: bodyBytes == null
            ? request.body
            : (bodyBytes is Uint8List
                  ? bodyBytes
                  : Uint8List.fromList(bodyBytes)),
        queryParameters: Map<String, dynamic>.of(request.queryParameters),
        cancelToken: cancelToken,
        options: Options(
          method: request.method.name.toUpperCase(),
          headers: headers,
          contentType: _contentTypeFor(request),
          connectTimeout: request.timeout,
          sendTimeout: request.timeout,
          receiveTimeout: request.timeout,
        ),
      );
      final statusCode = response.statusCode;
      if (statusCode == null) {
        // Dio always sets the status of a real response; stay fail-closed.
        throw const UnknownFailure();
      }
      if (!isStatusProbe && statusCode >= 200 && statusCode < 300) {
        _onServerReachable?.call();
      }
      return HttpResponse(
        statusCode: statusCode,
        headers: response.headers.map,
        bodyBytes: response.data ?? const <int>[],
      );
    } on DioException catch (error) {
      final failure = mapDioFailure(error);
      if (!isStatusProbe) {
        if (failure is HttpFailure &&
            failure.statusCode >= 400 &&
            failure.statusCode < 500) {
          _onServerReachable?.call();
        } else if (failure is UnavailableFailure ||
            (failure is TimeoutFailure && failure.beforeSend)) {
          _onServerUnreachable?.call();
        }
      }
      if (failure is HttpFailure &&
          failure.isSessionRevoked &&
          !_isExcludedFromRevocationHook(request.path)) {
        final bearerToken = _extractBearerToken(requestHeaders);
        if (bearerToken != null) {
          await _notifySessionRevoked(bearerToken);
        }
      }
      throw failure;
    } finally {
      await requestSubscription?.cancel();
      await scopeSubscription?.cancel();
    }
  }

  Future<void> _awaitBeforeRequest(
    BeforeRequestHook hook,
    HttpRequest request,
    CancellationToken? token,
  ) async {
    final hookFuture = hook(request);
    if (token == null) {
      await hookFuture;
      return;
    }
    if (token.isCancelled) {
      unawaited(hookFuture.catchError((Object _) {}));
      throw const CancelledFailure();
    }
    final completer = Completer<void>();
    final subscription = token.onCancel(() {
      if (!completer.isCompleted) {
        completer.completeError(const CancelledFailure());
      }
    });
    hookFuture.then(
      (_) {
        if (!completer.isCompleted) completer.complete();
      },
      onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      },
    );
    try {
      await completer.future;
    } finally {
      await subscription.cancel();
    }
  }

  static String _normalizePath(String rawPath) {
    var path = rawPath.split('?').first.split('#').first.toLowerCase();
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return path;
  }

  static bool _isPublicInfraPrefix(String path) =>
      path == '/q/health' ||
      path.startsWith('/q/health/') ||
      path == '/q/openapi' ||
      path.startsWith('/q/openapi/');

  static bool _isExcludedFromRevocationHook(String rawPath) {
    final path = _normalizePath(rawPath);
    return _revocationExcludedPaths.contains(path) ||
        _isPublicInfraPrefix(path);
  }

  static bool _isExcludedFromPendingSyncHook(String rawPath) {
    final path = _normalizePath(rawPath);
    return _pendingSyncExcludedPaths.contains(path) ||
        _isPublicInfraPrefix(path);
  }

  static Map<String, String> _replaceBearerHeader(
    Map<String, String> headers,
    String replacementToken,
  ) {
    final updated = <String, String>{};
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'authorization') continue;
      updated[entry.key] = entry.value;
    }
    updated['Authorization'] = 'Bearer $replacementToken';
    return updated;
  }

  static String? _extractBearerToken(Map<String, String> headers) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'authorization') {
        final value = entry.value.trim();
        if (value.length > 7 &&
            value.substring(0, 7).toLowerCase() == 'bearer ') {
          final token = value.substring(7).trim();
          return token.isEmpty ? null : token;
        }
      }
    }
    return null;
  }

  /// Deduplicates concurrent `401 SESSION_REVOKED` notifications for the same
  /// bearer token so parallel requests share one cleanup without suppressing
  /// a notification belonging to a newer session's token.
  Future<void> _notifySessionRevoked(String bearerToken) async {
    final handler = _onSessionRevoked;
    if (handler == null) return;
    while (true) {
      final pending = _revocationInFlight;
      if (pending == null) break;
      final sameToken = _revocationInFlightToken == bearerToken;
      try {
        await pending;
      } on Object {
        // Keep surfacing the original HttpFailure to the caller.
      }
      if (sameToken) return;
    }
    final task = () async {
      try {
        await handler(bearerToken);
      } on Object {
        // Keep surfacing the original HttpFailure to the caller.
      }
    }();
    _revocationInFlight = task;
    _revocationInFlightToken = bearerToken;
    try {
      await task;
    } finally {
      if (identical(_revocationInFlight, task)) {
        _revocationInFlight = null;
        _revocationInFlightToken = null;
      }
    }
  }

  /// Builds per-request headers with a single canonical `Accept-Language`
  /// entry, honoring a validated explicit override or falling back to the
  /// centralized provider.
  Map<String, dynamic> _headersFor(Map<String, String> requestHeaders) {
    final headers = <String, dynamic>{};
    String? explicitOverride;
    for (final entry in requestHeaders.entries) {
      if (entry.key.toLowerCase() == 'accept-language') {
        final sanitized = sanitizeAcceptLanguageHeader(entry.value);
        if (sanitized != null) {
          explicitOverride = sanitized;
        }
        continue;
      }
      headers[entry.key] = entry.value;
    }
    final acceptLanguage =
        explicitOverride ??
        sanitizeAcceptLanguage(_resolveAcceptLanguage?.call());
    if (acceptLanguage != null) {
      headers['Accept-Language'] = acceptLanguage;
    }
    return headers;
  }

  /// Content type applied by the adapter. Text bodies default to JSON when
  /// the caller did not choose one; binary bodies ([HttpRequest.bodyBytes])
  /// carry their own framing header (for example multipart form data) and
  /// are never defaulted.
  static String? _contentTypeFor(HttpRequest request) {
    if (request.body == null) return null;
    final hasContentType = request.headers.keys.any(
      (key) => key.toLowerCase() == 'content-type',
    );
    return hasContentType ? null : Headers.jsonContentType;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _dio.close(force: true);
  }
}
