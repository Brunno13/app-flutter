import 'dart:async';

import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/loopback_server.dart';

void main() {
  test(
    'runs onBeforeRequest for normal requests and skips bypass flag',
    () async {
      final server = await LoopbackServer.start();
      addTearDown(server.stop);
      final hookPaths = <String>[];
      final transport = DioHttpTransport(
        baseUrl: Uri.parse(server.origin),
        onBeforeRequest: (request) async {
          hookPaths.add(request.path);
        },
      );
      addTearDown(transport.dispose);

      await transport.send(
        HttpRequest(method: HttpMethod.get, path: '/feature/items'),
      );
      await transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/auth/sessions',
          bypassPendingSync: true,
        ),
      );

      expect(hookPaths, ['/feature/items']);
    },
  );

  test('skips excluded infrastructure routes in onBeforeRequest', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final hookPaths = <String>[];
    final transport = DioHttpTransport(
      baseUrl: Uri.parse(server.origin),
      onBeforeRequest: (request) async {
        hookPaths.add(request.path);
      },
    );
    addTearDown(transport.dispose);

    for (final path in [
      '/status',
      '/q/health',
      '/q/health/ready',
      '/q/openapi',
      '/auth/login',
      '/auth/refresh',
      '/auth/session',
      '/auth/logout',
    ]) {
      await transport.send(HttpRequest(method: HttpMethod.get, path: path));
    }

    expect(hookPaths, isEmpty);
  });

  test('cancellation during onBeforeRequest fails fast without cancelling the shared hook', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final gate = Completer<void>();
    var hookCompleted = false;
    final transport = DioHttpTransport(
      baseUrl: Uri.parse(server.origin),
      onBeforeRequest: (_) async {
        await gate.future;
        hookCompleted = true;
      },
    );
    addTearDown(transport.dispose);

    final token = CancellationToken();
    final pending = transport.send(
      HttpRequest(
        method: HttpMethod.get,
        path: '/feature/items',
        cancelToken: token,
      ),
    );
    await pumpEventQueue();
    token.cancel();

    await expectLater(pending, throwsA(isA<CancelledFailure>()));
    expect(token.hasListeners, isFalse);
    expect(server.requests, isEmpty);

    gate.complete();
    await pumpEventQueue();
    expect(hookCompleted, isTrue);
  });

  test('passive reachability callbacks track API replies and pre-transmission failures', () async {
    var status = 200;
    final server = await LoopbackServer.start(
      handler: (request) async {
        request.response.statusCode = status;
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    var reachableCount = 0;
    var unreachableCount = 0;
    final transport = DioHttpTransport(
      baseUrl: Uri.parse(server.origin),
      onServerReachable: () => reachableCount++,
      onServerUnreachable: () => unreachableCount++,
    );
    addTearDown(transport.dispose);

    // /status itself must not emit passive callbacks.
    await transport.send(HttpRequest(method: HttpMethod.get, path: '/status'));
    expect(reachableCount, 0);

    await transport.send(
      HttpRequest(method: HttpMethod.get, path: '/profile/me'),
    );
    expect(reachableCount, 1);

    status = 404;
    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/missing')),
      throwsA(isA<HttpFailure>()),
    );
    expect(reachableCount, 2);

    status = 502;
    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/gateway')),
      throwsA(isA<HttpFailure>()),
    );
    expect(reachableCount, 2);

    await server.stop();
    await expectLater(
      transport.send(HttpRequest(method: HttpMethod.get, path: '/profile/me')),
      throwsA(isA<UnavailableFailure>()),
    );
    expect(unreachableCount, 1);
  });

  test('refreshes rotated Bearer token after onBeforeRequest and fails closed on session switch', () async {
    final receivedAuth = <String?>[];
    final server = await LoopbackServer.start(
      handler: (request) async {
        receivedAuth.add(request.headers.value('authorization'));
        request.response.statusCode = 200;
        await request.response.close();
      },
    );
    addTearDown(server.stop);

    var snapshot = const TransportAuthSnapshot(
      userId: 'user-1',
      sessionId: 'sess-1',
      accessToken: 'token-1',
    );
    TransportAuthSnapshot? nextAfterHook = const TransportAuthSnapshot(
      userId: 'user-1',
      sessionId: 'sess-1',
      accessToken: 'token-2',
    );
    final transport = DioHttpTransport(
      baseUrl: Uri.parse(server.origin),
      resolveAuthSnapshot: () => snapshot,
      onBeforeRequest: (_) async {
        final next = nextAfterHook;
        if (next != null) {
          snapshot = next;
        }
      },
    );
    addTearDown(transport.dispose);

    // Same session rotated accessToken during beforeRequest -> upgrades header.
    await transport.send(
      HttpRequest(
        method: HttpMethod.post,
        path: '/tasks',
        headers: const {'Authorization': 'Bearer token-1'},
        body: '{}',
      ),
    );
    expect(receivedAuth, ['Bearer token-2']);

    // Account switch during beforeRequest -> fails closed without dispatching.
    nextAfterHook = const TransportAuthSnapshot(
      userId: 'user-2',
      sessionId: 'sess-2',
      accessToken: 'token-3',
    );
    await expectLater(
      transport.send(
        HttpRequest(
          method: HttpMethod.post,
          path: '/tasks',
          headers: const {'Authorization': 'Bearer token-2'},
          body: '{}',
        ),
      ),
      throwsA(isA<CancelledFailure>()),
    );
    expect(receivedAuth, ['Bearer token-2']);
  });
}
