import 'dart:async';
import 'dart:io' as io;

import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/loopback_server.dart';

void main() {
  DioHttpTransport transportFor(String origin, {Duration? timeout}) =>
      timeout == null
      ? DioHttpTransport(baseUrl: Uri.parse(origin))
      : DioHttpTransport(baseUrl: Uri.parse(origin), timeout: timeout);

  test('sends GET with query parameters and headers', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    final result = await transport.send(
      HttpRequest(
        method: HttpMethod.get,
        path: '/notes',
        queryParameters: const {'page': '2', 'q': 'flutter'},
        headers: const {'x-test': 'loopback'},
      ),
    );

    expect(result.statusCode, 200);
    expect(result.bodyUtf8(), '{}');

    final recorded = server.requests.single;
    expect(recorded.method, 'GET');
    expect(recorded.uri.path, '/notes');
    expect(recorded.uri.queryParameters, {'page': '2', 'q': 'flutter'});
    expect(recorded.headers.value('x-test'), 'loopback');
  });

  test('sends sanitized default User-Agent header when configured', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = DioHttpTransport(
      baseUrl: Uri.parse(server.origin),
      userAgent: 'iPhone de João 📱\r\n(iOS 27.2)',
    );
    addTearDown(transport.dispose);

    await transport.send(
      HttpRequest(method: HttpMethod.post, path: '/auth/login', body: '{}'),
    );

    expect(
      server.requests.single.headers.value('user-agent'),
      'iPhone de Joao (iOS 27.2)',
    );
  });

  test('posts the body as UTF-8 with the default JSON content type', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await transport.send(
      HttpRequest(
        method: HttpMethod.post,
        path: '/notes',
        body: '{"title":"olá"}',
      ),
    );

    final recorded = server.requests.single;
    expect(recorded.method, 'POST');
    expect(recorded.body, '{"title":"olá"}');
    expect(
      recorded.headers.value('content-type'),
      startsWith('application/json'),
    );
  });

  test('respects an explicit content type', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await transport.send(
      HttpRequest(
        method: HttpMethod.post,
        path: '/notes',
        headers: const {'content-type': 'text/plain'},
        body: 'plain body',
      ),
    );

    expect(server.requests.single.headers.value('content-type'), 'text/plain');
  });

  test(
    'sends a binary body as raw bytes without text transformation',
    () async {
      final server = await LoopbackServer.start();
      addTearDown(server.stop);
      final transport = transportFor(server.origin);
      addTearDown(transport.dispose);

      // A multipart upload body: bytes that are not valid UTF-8 text and
      // must cross the transport unchanged.
      final bytes = <int>[0, 137, 80, 78, 71, 13, 10, 26, 10, 255, 45, 45];
      await transport.send(
        HttpRequest(
          method: HttpMethod.put,
          path: '/upload',
          headers: const {'content-type': 'multipart/form-data; boundary=x'},
          bodyBytes: bytes,
        ),
      );

      final recorded = server.requests.single;
      expect(recorded.bodyBytes, bytes);
      expect(
        recorded.headers.value('content-type'),
        'multipart/form-data; boundary=x',
      );
    },
  );

  test('keeps the configured base URL path prefix', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor('${server.origin}/api/v1');
    addTearDown(transport.dispose);

    await transport.send(HttpRequest(method: HttpMethod.get, path: '/notes'));

    expect(server.requests.single.uri.path, '/api/v1/notes');
  });

  test('reads response headers case-insensitively', () async {
    final server = await LoopbackServer.start(
      handler: (request) async {
        request.response.headers.set('x-server', 'loopback');
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    final result = await transport.send(
      HttpRequest(method: HttpMethod.get, path: '/'),
    );

    expect(result.header('X-Server'), 'loopback');
  });

  test('reports redirects without contacting another origin', () async {
    final target = await LoopbackServer.start();
    addTearDown(target.stop);
    final origin = await LoopbackServer.start(
      handler: (request) async {
        await request.response.redirect(target.uri('/other'));
      },
    );
    addTearDown(origin.stop);
    final transport = transportFor(origin.origin);
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/notes')),
      throwsA(isA<HttpFailure>().having((e) => e.statusCode, 'status', 302)),
    );
    expect(target.requests, isEmpty);
  });

  test('maps a real failed TLS handshake to unavailability', () async {
    // A server with no certificate cannot complete the handshake.
    final server = await io.HttpServer.bindSecure(
      io.InternetAddress.loopbackIPv4,
      0,
      io.SecurityContext(),
    );
    addTearDown(() => server.close(force: true));
    server.listen(
      (request) => fail('Unexpected HTTP request'),
      onError: (Object _) {},
    );
    final transport = transportFor(
      Uri(
        scheme: 'https',
        host: server.address.address,
        port: server.port,
      ).toString(),
    );
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/')),
      throwsA(isA<UnavailableFailure>()),
    );
  });

  test('maps 404 to a client HttpFailure', () async {
    final server = await LoopbackServer.start(
      handler: (request) async {
        request.response.statusCode = 404;
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/missing')),
      throwsA(
        isA<HttpFailure>()
            .having((failure) => failure.statusCode, 'statusCode', 404)
            .having((failure) => failure.isClientError, 'isClientError', true)
            .having((failure) => failure.isServerError, 'isServerError', false),
      ),
    );
  });

  test('maps 500 to a server HttpFailure', () async {
    final server = await LoopbackServer.start(
      handler: (request) async {
        request.response.statusCode = 500;
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/boom')),
      throwsA(
        isA<HttpFailure>()
            .having((failure) => failure.statusCode, 'statusCode', 500)
            .having((failure) => failure.isServerError, 'isServerError', true),
      ),
    );
  });

  test('times out a request that never receives a response', () async {
    final server = await LoopbackServer.start(handler: (request) async {});
    addTearDown(server.stop);
    // A short base budget keeps a broken override from hanging the suite.
    final transport = transportFor(
      server.origin,
      timeout: const Duration(seconds: 5),
    );
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/slow',
          timeout: const Duration(milliseconds: 250),
        ),
      ),
      throwsA(isA<TimeoutFailure>()),
    );
  });

  test('applies the transport default timeout', () async {
    final server = await LoopbackServer.start(handler: (request) async {});
    addTearDown(server.stop);
    final transport = transportFor(
      server.origin,
      timeout: const Duration(milliseconds: 250),
    );
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/slow')),
      throwsA(isA<TimeoutFailure>()),
    );
  });

  test(
    'a reusable token detaches after success, HTTP error and timeout',
    () async {
      final server = await LoopbackServer.start(
        handler: (request) async {
          if (request.uri.path == '/slow') return;
          if (request.uri.path == '/error') request.response.statusCode = 500;
          await request.response.close();
        },
      );
      addTearDown(server.stop);
      final transport = transportFor(server.origin);
      addTearDown(transport.dispose);
      final token = CancellationToken();
      HttpRequest request(String path, {Duration? timeout}) => HttpRequest(
        method: HttpMethod.get,
        path: path,
        cancelToken: token,
        timeout: timeout,
      );

      for (var i = 0; i < 20; i++) {
        await transport.send(request('/ok'));
        expect(token.hasListeners, isFalse);
      }
      await expectLater(
        transport.send(request('/error')),
        throwsA(isA<HttpFailure>()),
      );
      expect(token.hasListeners, isFalse);
      await expectLater(
        transport.send(
          request('/slow', timeout: const Duration(milliseconds: 250)),
        ),
        throwsA(isA<TimeoutFailure>()),
      );
      expect(token.hasListeners, isFalse);
      expect(token.isCancelled, isFalse);
    },
  );

  test('a shared token cancels only the requests still in flight', () async {
    final bothPending = Completer<void>();
    var pending = 0;
    final server = await LoopbackServer.start(
      handler: (request) async {
        if (request.uri.path == '/fast') {
          await request.response.close();
        } else if (++pending == 2) {
          bothPending.complete();
        }
      },
    );
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);
    final token = CancellationToken();
    HttpRequest request(String path) =>
        HttpRequest(method: HttpMethod.get, path: path, cancelToken: token);
    final checks = [
      for (final path in ['/one', '/two'])
        expectLater(
          transport.send(request(path)),
          throwsA(isA<CancelledFailure>()),
        ),
    ];
    await bothPending.future.timeout(const Duration(seconds: 5));
    expect((await transport.send(request('/fast'))).statusCode, 200);
    expect(token.hasListeners, isTrue);
    token.cancel();
    await Future.wait(checks);
    expect(token.hasListeners, isFalse);
    await expectLater(
      transport.send(request('/late')),
      throwsA(isA<CancelledFailure>()),
    );
    expect(server.requests, hasLength(3));
  });

  test('fails immediately with a pre-cancelled token', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    final token = CancellationToken()..cancel();

    await expectLater(
      transport.send(
        HttpRequest(method: HttpMethod.get, path: '/notes', cancelToken: token),
      ),
      throwsA(isA<CancelledFailure>()),
    );
    expect(server.requests, isEmpty);
  });

  test('maps a refused connection to UnavailableFailure', () async {
    final server = await LoopbackServer.start();
    final origin = server.origin;
    await server.stop();
    final transport = transportFor(origin);
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/notes')),
      throwsA(isA<UnavailableFailure>()),
    );
  });

  test('rejects unsafe base URLs without echoing the address', () {
    // Uris are constructed programmatically so the SAST insecure-URI rule
    // stays quiet: the test proves rejection, not endorsement.
    Object? captured;
    try {
      DioHttpTransport(
        baseUrl: Uri(
          scheme: 'https',
          userInfo: 'user:private-marker',
          host: 'api.example.com',
          path: '/v1',
        ),
      );
    } on StateError catch (error) {
      captured = error;
    }

    expect(captured, isA<StateError>());
    final message = (captured! as StateError).message;
    expect(message, isNot(contains('private-marker')));
    expect(message, isNot(contains('api.example.com')));

    // Plain HTTP beyond loopback development endpoints is rejected too.
    expect(
      () => DioHttpTransport(
        baseUrl: Uri(scheme: 'http', host: 'example.com'),
      ),
      throwsStateError,
    );
  });

  test('accepts HTTPS endpoints beyond loopback', () {
    final transport = DioHttpTransport(
      baseUrl: Uri.parse('https://api.example.com/v1'),
    );
    transport.dispose();
  });

  test('dispose is idempotent and blocks later requests', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);

    transport.dispose();
    transport.dispose();

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/notes')),
      throwsStateError,
    );
  });

  test('rejects a non-positive base timeout', () {
    for (final timeout in [Duration.zero, const Duration(seconds: -1)]) {
      expect(
        () => DioHttpTransport(
          baseUrl: Uri(scheme: 'https', host: 'api.example.com'),
          timeout: timeout,
        ),
        throwsArgumentError,
        reason: 'timeout $timeout must be rejected',
      );
    }
  });

  test('keeps a base URL path prefix without duplicating slashes', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor('${server.origin}/api/v1/');
    addTearDown(transport.dispose);

    await transport.send(HttpRequest(method: HttpMethod.get, path: '/notes'));

    expect(server.requests.single.uri.path, '/api/v1/notes');
  });

  test('supports PUT and DELETE methods', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await transport.send(
      HttpRequest(
        method: HttpMethod.put,
        path: '/notes/1',
        body: '{"title":"updated"}',
      ),
    );
    await transport.send(
      HttpRequest(method: HttpMethod.delete, path: '/notes/1'),
    );

    expect(server.requests.map((record) => record.method), ['PUT', 'DELETE']);
    expect(server.requests.first.body, '{"title":"updated"}');
    expect(server.requests.last.body, isEmpty);
  });

  test('returns an empty body for 204 responses', () async {
    final server = await LoopbackServer.start(
      handler: (request) async {
        request.response.statusCode = 204;
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    final result = await transport.send(
      HttpRequest(method: HttpMethod.delete, path: '/notes/1'),
    );

    expect(result.statusCode, 204);
    expect(result.bodyBytes, isEmpty);
  });

  test('stays usable after a failed request', () async {
    final server = await LoopbackServer.start(
      handler: (request) async {
        if (request.uri.path == '/fail') {
          request.response.statusCode = 500;
        }
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/fail')),
      throwsA(isA<HttpFailure>()),
    );

    final result = await transport.send(
      HttpRequest(method: HttpMethod.get, path: '/ok'),
    );
    expect(result.statusCode, 200);
  });

  test(
    'cancelling one request leaves a concurrent request untouched',
    () async {
      final server = await LoopbackServer.start(
        handler: (request) async {
          if (request.uri.path == '/slow') {
            await Future<void>.delayed(const Duration(milliseconds: 400));
          }
          request.response.statusCode = 200;
          await request.response.close();
        },
      );
      addTearDown(server.stop);
      final transport = transportFor(server.origin);
      addTearDown(transport.dispose);

      final slowToken = CancellationToken();
      final slow = transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/slow',
          cancelToken: slowToken,
        ),
      );
      final fast = transport.send(
        HttpRequest(method: HttpMethod.get, path: '/fast'),
      );

      slowToken.cancel();
      await expectLater(slow, throwsA(isA<CancelledFailure>()));

      final fastResult = await fast;
      expect(fastResult.statusCode, 200);
    },
  );

  test('percent-encodes unsafe path characters end-to-end', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final transport = transportFor(server.origin);
    addTearDown(transport.dispose);

    await transport.send(
      HttpRequest(method: HttpMethod.get, path: '/a b\nc\td'),
    );

    // Raw whitespace and control characters never reach the wire: the server
    // sees a single encoded path, so a path cannot split the request line.
    final recorded = server.requests.single;
    expect(recorded.uri.path, '/a%20b%0Ac%09d');
    expect(recorded.uri.toString(), isNot(contains(' ')));
  });

  group('centralized 401 SESSION_REVOKED hook', () {
    test('fires once with bearer token on any protected route and deduplicates concurrent replies', () async {
      final gate = Completer<void>();
      final revokedTokens = <String?>[];
      final server = await LoopbackServer.start(
        handler: (request) async {
          request.response.statusCode = 401;
          request.response.headers.contentType = io.ContentType.json;
          request.response.write(
            '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED","detail":"Session is no longer active"}',
          );
          await request.response.close();
        },
      );
      addTearDown(server.stop);
      final transport = DioHttpTransport(
        baseUrl: Uri.parse(server.origin),
        onSessionRevoked: (token) async {
          revokedTokens.add(token);
          await gate.future;
        },
      );
      addTearDown(transport.dispose);

      final first = transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/future-feature/items',
          headers: const {'Authorization': 'Bearer revoked-token-1'},
        ),
      );
      final second = transport.send(
        HttpRequest(
          method: HttpMethod.put,
          path: '/profile/me',
          headers: const {'Authorization': 'Bearer revoked-token-1'},
          body: '{"name":"Test"}',
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(revokedTokens, ['revoked-token-1']);
      gate.complete();

      await expectLater(
        first,
        throwsA(
          isA<HttpFailure>().having(
            (e) => e.isSessionRevoked,
            'isSessionRevoked',
            isTrue,
          ),
        ),
      );
      await expectLater(
        second,
        throwsA(
          isA<HttpFailure>().having(
            (e) => e.isSessionRevoked,
            'isSessionRevoked',
            isTrue,
          ),
        ),
      );
      expect(revokedTokens, hasLength(1));
    });

    test('skips public and logout routes and plain 401 responses', () async {
      var sendRevokedCode = true;
      final calls = <String?>[];
      final server = await LoopbackServer.start(
        handler: (request) async {
          request.response.statusCode = 401;
          request.response.headers.contentType = io.ContentType.json;
          request.response.write(
            sendRevokedCode
                ? '{"code":"SESSION_REVOKED"}'
                : '{"title":"Unauthorized","status":401}',
          );
          await request.response.close();
        },
      );
      addTearDown(server.stop);
      final transport = DioHttpTransport(
        baseUrl: Uri.parse(server.origin),
        onSessionRevoked: (token) async => calls.add(token),
      );
      addTearDown(transport.dispose);

      for (final path in [
        '/auth/login',
        '/auth/refresh',
        '/auth/logout',
        '/status',
        '/q/health',
        '/q/health/ready',
        '/q/openapi',
      ]) {
        await expectLater(
          transport.send(
            HttpRequest(
              method: HttpMethod.post,
              path: path,
              headers: const {'Authorization': 'Bearer revoked-token'},
            ),
          ),
          throwsA(isA<HttpFailure>()),
        );
      }
      expect(calls, isEmpty);

      sendRevokedCode = false;
      await expectLater(
        transport.send(
          HttpRequest(
            method: HttpMethod.get,
            path: '/profile/me',
            headers: const {'Authorization': 'Bearer expired-token'},
          ),
        ),
        throwsA(
          isA<HttpFailure>().having(
            (e) => e.isSessionRevoked,
            'isSessionRevoked',
            isFalse,
          ),
        ),
      );
      expect(calls, isEmpty);
    });

    test(
      'ignores 401 SESSION_REVOKED when request carried no Bearer token',
      () async {
        final calls = <String?>[];
        final server = await LoopbackServer.start(
          handler: (request) async {
            request.response.statusCode = 401;
            request.response.headers.contentType = io.ContentType.json;
            request.response.write('{"code":"SESSION_REVOKED"}');
            await request.response.close();
          },
        );
        addTearDown(server.stop);
        final transport = DioHttpTransport(
          baseUrl: Uri.parse(server.origin),
          onSessionRevoked: (token) async => calls.add(token),
        );
        addTearDown(transport.dispose);

        await expectLater(
          transport.send(
            HttpRequest(method: HttpMethod.get, path: '/future-public-route'),
          ),
          throwsA(
            isA<HttpFailure>().having(
              (e) => e.isSessionRevoked,
              'isSessionRevoked',
              isTrue,
            ),
          ),
        );
        expect(calls, isEmpty);
      },
    );

    test('does not suppress a newer session token while an older token revocation is in flight', () async {
      final firstGate = Completer<void>();
      final calls = <String?>[];
      final server = await LoopbackServer.start(
        handler: (request) async {
          request.response.statusCode = 401;
          request.response.headers.contentType = io.ContentType.json;
          request.response.write('{"code":"SESSION_REVOKED"}');
          await request.response.close();
        },
      );
      addTearDown(server.stop);
      final transport = DioHttpTransport(
        baseUrl: Uri.parse(server.origin),
        onSessionRevoked: (token) async {
          calls.add(token);
          if (token == 'stale-token-1') {
            await firstGate.future;
          }
        },
      );
      addTearDown(transport.dispose);

      final first = transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/profile/me',
          headers: const {'Authorization': 'Bearer stale-token-1'},
        ),
      );
      final second = transport.send(
        HttpRequest(
          method: HttpMethod.put,
          path: '/profile/me',
          headers: const {'Authorization': 'Bearer current-token-2'},
          body: '{"name":"Test"}',
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(calls, ['stale-token-1']);
      firstGate.complete();

      await expectLater(first, throwsA(isA<HttpFailure>()));
      await expectLater(second, throwsA(isA<HttpFailure>()));
      expect(calls, ['stale-token-1', 'current-token-2']);
    });
  });

  group('centralized Accept-Language header', () {
    test('injects dynamic Accept-Language, honors validated overrides, deduplicates casing and drops invalid tags', () async {
      final server = await LoopbackServer.start();
      addTearDown(server.stop);
      String? currentTag = 'en';
      final transport = DioHttpTransport(
        baseUrl: Uri.parse(server.origin),
        resolveAcceptLanguage: () => currentTag,
      );
      addTearDown(transport.dispose);

      // 1. Default dynamic value (`en`).
      await transport.send(
        HttpRequest(method: HttpMethod.get, path: '/app/menu'),
      );
      expect(server.requests.last.headers['accept-language'], ['en']);

      // 2. Dynamic update (`pt-BR`) applies without recreating the transport.
      currentTag = 'pt-BR';
      await transport.send(
        HttpRequest(method: HttpMethod.get, path: '/app/home'),
      );
      expect(server.requests.last.headers['accept-language'], ['pt-BR']);

      // 3. Explicit case-insensitive override is preserved without duplication.
      await transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/app/home',
          headers: const {'accept-language': 'en-US'},
        ),
      );
      expect(server.requests.last.headers['accept-language'], ['en-US']);

      // 4. Valid RFC 9110 language-range override is preserved.
      await transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/app/home',
          headers: const {'Accept-Language': 'en-US, pt-BR;q=0.8'},
        ),
      );
      expect(server.requests.last.headers['accept-language'], [
        'en-US, pt-BR;q=0.8',
      ]);

      // 5. Empty or whitespace override falls back to the central language.
      await transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/app/home',
          headers: const {'accept-language': '   '},
        ),
      );
      expect(server.requests.last.headers['accept-language'], ['pt-BR']);

      // 6. Malformed/CRLF override falls back to the central language.
      await transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/app/home',
          headers: const {'accept-language': 'en\r\nX-Injected: 1'},
        ),
      );
      expect(server.requests.last.headers['accept-language'], ['pt-BR']);

      // 7. Duplicate keys with different casing collapse to one canonical value.
      await transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/app/home',
          headers: const {'Accept-Language': 'en', 'accept-language': 'pt-BR'},
        ),
      );
      expect(server.requests.last.headers['accept-language'], ['pt-BR']);

      // 8. Invalid or null central value is safely omitted.
      currentTag = 'pt-BR\r\nX-Injected: 1';
      await transport.send(
        HttpRequest(method: HttpMethod.get, path: '/status'),
      );
      expect(server.requests.last.headers['accept-language'], isNull);

      currentTag = null;
      await transport.send(
        HttpRequest(method: HttpMethod.get, path: '/status'),
      );
      expect(server.requests.last.headers['accept-language'], isNull);
    });
  });
}
