import 'dart:convert';
import 'dart:io';

/// A request recorded by [LoopbackServer].
class RecordedRequest {
  const RecordedRequest({
    required this.method,
    required this.uri,
    required this.headers,
    required this.body,
    required this.bodyBytes,
  });

  final String method;
  final Uri uri;
  final HttpHeaders headers;

  /// UTF-8 decoding of [bodyBytes]; binary bodies decode with replacement
  /// characters, so byte-level assertions must use [bodyBytes].
  final String body;

  /// The raw request body, exactly as received.
  final List<int> bodyBytes;
}

/// Loopback HTTP server used by transport tests.
///
/// Records every request and answers with [handler] when provided; the
/// default replies 200 with `{}`. Handler exceptions are swallowed so a
/// failing expectation cannot crash the test isolate; assertions run on the
/// recorded state after the client call settles.
class LoopbackServer {
  LoopbackServer._(this._server);

  static Future<LoopbackServer> start({
    Future<void> Function(HttpRequest request)? handler,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final instance = LoopbackServer._(server);
    server.listen((request) async {
      try {
        final bytes = <int>[];
        await for (final chunk in request) {
          bytes.addAll(chunk);
        }
        final body = utf8.decode(bytes, allowMalformed: true);
        instance.requests.add(
          RecordedRequest(
            method: request.method,
            uri: request.uri,
            headers: request.headers,
            body: body,
            bodyBytes: bytes,
          ),
        );
        if (handler != null) {
          await handler(request);
        } else {
          request.response
            ..statusCode = 200
            ..write('{}');
          await request.response.close();
        }
      } on Object {
        // Keep the isolate alive when a client aborts or a test fails
        // mid-request; the suite asserts on recorded state instead.
      }
    });
    return instance;
  }

  final HttpServer _server;
  final requests = <RecordedRequest>[];

  int get port => _server.port;

  /// Origin such as `http://127.0.0.1:52341`, usable as a base URL.
  String get origin => 'http://127.0.0.1:${_server.port}';

  Uri uri(String path) => Uri.parse('$origin$path');

  Future<void> stop() => _server.close(force: true);
}
