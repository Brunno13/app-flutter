import 'dart:typed_data';

import 'package:app_flutter/shared/data/network/device_user_agent.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:dio/dio.dart';

import 'dio_failure_mapper.dart';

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
  /// [timeout] budget applied to connection, send and receive.
  factory DioHttpTransport({
    required Uri baseUrl,
    Duration timeout = const Duration(seconds: 30),
    String? userAgent,
  }) {
    _validateBaseUrl(baseUrl);
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout', 'must be positive');
    }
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
          connectTimeout: timeout,
          sendTimeout: timeout,
          receiveTimeout: timeout,
        ),
      ),
    );
  }

  DioHttpTransport._(this._dio);

  final Dio _dio;
  bool _disposed = false;

  static const Set<String> _loopbackHosts = {'localhost', '127.0.0.1', '::1'};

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
    final token = request.cancelToken;
    if (token != null && token.isCancelled) {
      throw const CancelledFailure();
    }

    final cancelToken = token == null ? null : CancelToken();
    final subscription = cancelToken == null
        ? null
        : token!.onCancel(cancelToken.cancel);

    try {
      final bodyBytes = request.bodyBytes;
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
          headers: Map<String, dynamic>.of(request.headers),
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
      return HttpResponse(
        statusCode: statusCode,
        headers: response.headers.map,
        bodyBytes: response.data ?? const <int>[],
      );
    } on DioException catch (error) {
      throw mapDioFailure(error);
    } finally {
      await subscription?.cancel();
    }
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
