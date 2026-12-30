import 'dart:async';
import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/menu/data/mappers/menu_response_mapper.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache.dart';
import 'package:app_flutter/features/menu/data/repositories/menu_call_credentials.dart';
import 'package:app_flutter/features/menu/data/repositories/quarkus_menu_repository.dart';
import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/data/network/feature_read_backoff.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/load_objectbox_library.dart';

class _FakeCredentials implements MenuCallCredentials {
  _FakeCredentials({this.accessToken = 'token-1'});

  @override
  String? accessToken;

  @override
  String? userId = 'user-1';
}

class _FakeAuth implements AuthRepository {
  AuthSession? session = AuthSession(
    user: AuthUser(
      id: 'user-1',
      name: 'Alex',
      email: 'alex@example.org',
      roles: const ['USER'],
    ),
    issuedAt: DateTime.utc(2026, 12, 27, 20),
    expiresAt: DateTime.utc(2026, 12, 27, 21),
    refreshExpiresAt: DateTime.utc(2027, 1, 3, 20),
    sessionExpiresAt: DateTime.utc(2027, 1, 26, 20),
    sessionId: 'sid-1',
  );
  int renewals = 0;
  AuthSession? renewResult;
  void Function()? onRenew;

  @override
  AuthSession? get currentSession => session;

  @override
  Stream<AuthSession?> watchSession() => const Stream.empty();

  @override
  Future<RenewalOutcome> renew() async {
    renewals++;
    onRenew?.call();
    return renewResult == null ? RenewalOutcome.ended : RenewalOutcome.renewed;
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<LogoutOutcome> logout() => throw UnimplementedError();

  @override
  Future<RestoreOutcome> restoreLocal() => throw UnimplementedError();

  @override
  Future<RestoreOutcome> restore() => throw UnimplementedError();
}

class _FakeTransport implements HttpTransport {
  final List<HttpRequest> requests = [];
  Future<HttpResponse> Function(HttpRequest req)? handler;

  @override
  Future<HttpResponse> send(
    HttpRequest request, {
    CancellationToken? cancellationToken,
  }) async {
    requests.add(request);
    return handler!(request);
  }

  @override
  void dispose() {}
}

const String _sampleMenuJson = '''
{
  "generatedAt": "2026-12-27T21:00:00Z",
  "groups": [
    {
      "id": "z-last-alpha",
      "title": "Daily",
      "description": "Routine",
      "order": 2,
      "items": [
        {
          "featureId": "tasks",
          "title": "Tasks",
          "description": "Reminders",
          "icon": "tasks",
          "order": 9,
          "minAppVersion": "1.0.0",
          "badgeCount": 3,
          "badgeTone": "primary"
        },
        {
          "featureId": "reports",
          "title": "Reports",
          "description": "Metrics",
          "icon": "unknown_slug",
          "order": 1,
          "minAppVersion": "2.0.0",
          "badgeCount": 5,
          "badgeTone": "success"
        }
      ]
    },
    {
      "id": "a-first-alpha",
      "title": "Support",
      "order": 1,
      "items": [
        {
          "featureId": "help",
          "title": "Help",
          "icon": "help",
          "order": 1,
          "minAppVersion": "1.0.0",
          "badgeCount": null,
          "badgeTone": "neutral"
        }
      ]
    }
  ]
}
''';

void main() {
  test('a failed ObjectBox write cannot publish the HTTP catalog', () async {
    loadObjectBoxLibraryForTests();
    final transport = _FakeTransport()
      ..handler = (_) async => HttpResponse(
        statusCode: 200,
        headers: const {},
        bodyBytes: utf8.encode(_sampleMenuJson),
      );
    final repo = QuarkusMenuRepository(
      transport,
      _FakeAuth(),
      _FakeCredentials(),
      cache: MenuCache.lazy(
        () => throw StateError('storage unavailable'),
        environment: 'test',
        baseUrl: Uri.parse('https://api.example.org'),
      ),
    );
    addTearDown(repo.dispose);
    await expectLater(
      repo.loadMenu(forceRefresh: true),
      throwsA(isA<MenuUnexpectedFailure>()),
    );
    expect(transport.requests, hasLength(1));
    expect(repo.readCachedMenu(), isNull);
    await expectLater(repo.watchMenu(), emitsError(isA<StateError>()));
  });

  group('MenuResponseMapper', () {
    test('preserves exact server order and parses badges and versions', () {
      final catalog = MenuResponseMapper.parseCatalog(_sampleMenuJson);
      expect(catalog.groups.map((g) => g.id).toList(), [
        'z-last-alpha',
        'a-first-alpha',
      ]);
      final items = catalog.groups.first.items;
      expect(items.map((i) => i.featureId).toList(), ['tasks', 'reports']);
      expect(items[0].badgeCount, 3);
      expect(items[0].badgeTone, FeatureBadgeTone.primary);
      expect(items[1].badgeTone, FeatureBadgeTone.success);
      expect(items[1].minAppVersion, const AppVersion(2, 0, 0));
      expect(items[1].requiresUpdate(const AppVersion(1, 1, 0)), isTrue);
      expect(catalog.groups[1].items.single.badgeCount, isNull);
      expect(catalog.groups[1].items.single.badgeTone, isNull);
    });

    test('rejects malformed payloads and unsafe slugs', () {
      expect(
        () => MenuResponseMapper.parseCatalog('not-json'),
        throwsA(isA<MenuUnexpectedFailure>()),
      );
      expect(
        () => MenuResponseMapper.parseCatalog(
          '{"generatedAt":"2026-12-27T21:00:00Z","groups":[{"id":"g","title":"G","order":1,"items":[{"featureId":"../evil","title":"X","icon":"tasks","order":1}]}]}',
        ),
        throwsA(isA<MenuUnexpectedFailure>()),
      );
    });
  });

  test(
    'a late 401 from a previous session cannot renew the current one',
    () async {
      final transport = _FakeTransport();
      final auth = _FakeAuth();
      final credentials = _FakeCredentials();
      final repo = QuarkusMenuRepository(transport, auth, credentials);
      final opening = Completer<HttpResponse>();
      transport.handler = (_) => opening.future;
      final oldResult = repo.loadMenu();
      final rejection = expectLater(
        oldResult,
        throwsA(isA<MenuUnauthorizedFailure>()),
      );
      final oldSession = auth.session!;
      auth.session = AuthSession(
        user: oldSession.user,
        issuedAt: oldSession.issuedAt,
        expiresAt: oldSession.expiresAt,
        refreshExpiresAt: oldSession.refreshExpiresAt,
        sessionExpiresAt: oldSession.sessionExpiresAt,
        sessionId: 'sid-2',
      );
      credentials.accessToken = 'new-session-token';
      opening.completeError(const net.HttpFailure(401));
      await rejection;
      expect(auth.renewals, 0);
    },
  );

  test('an old response cannot restore a cleared catalog', () async {
    final transport = _FakeTransport();
    final repo = QuarkusMenuRepository(
      transport,
      _FakeAuth(),
      _FakeCredentials(),
    );
    final opening = Completer<HttpResponse>();
    transport.handler = (_) => opening.future;
    final oldResult = repo.loadMenu();
    final rejection = expectLater(
      oldResult,
      throwsA(isA<MenuCancelledFailure>()),
    );
    repo.clearCache();
    transport.handler = (_) async => HttpResponse(
      statusCode: 200,
      headers: const {},
      bodyBytes: utf8.encode(
        '{"generatedAt":"2026-12-27T21:00:00Z","groups":[]}',
      ),
    );
    await repo.loadMenu(forceRefresh: true);
    opening.complete(
      HttpResponse(
        statusCode: 200,
        headers: const {},
        bodyBytes: utf8.encode(_sampleMenuJson),
      ),
    );
    await rejection;
    expect((await repo.loadMenu()).groups, isEmpty);
    expect(transport.requests, hasLength(2));
  });

  test('Retry-After blocks reads until the deadline and survives cache invalidation', () async {
    var elapsed = Duration.zero;
    final backoff = FeatureReadBackoff(elapsed: () => elapsed);
    final transport = _FakeTransport();
    final repo = QuarkusMenuRepository(
      transport,
      _FakeAuth(),
      _FakeCredentials(),
      backoff: backoff,
    );
    transport.handler = (_) async =>
        throw const net.HttpFailure(429, retryAfter: Duration(seconds: 30));
    await expectLater(repo.loadMenu(), throwsA(isA<MenuRateLimitedFailure>()));
    repo.clearCache();
    elapsed = const Duration(seconds: 29);
    await expectLater(
      repo.loadMenu(),
      throwsA(
        isA<MenuRateLimitedFailure>().having(
          (failure) => failure.retryAfter,
          'remaining',
          const Duration(seconds: 1),
        ),
      ),
    );
    expect(transport.requests, hasLength(1));
    elapsed = const Duration(seconds: 30);
    transport.handler = (_) async => HttpResponse(
      statusCode: 200,
      headers: const {},
      bodyBytes: utf8.encode(_sampleMenuJson),
    );
    expect((await repo.loadMenu()).groups, isNotEmpty);
    expect(transport.requests, hasLength(2));
  });

  group('QuarkusMenuRepository', () {
    test('caches within session and clears on clearCache()', () async {
      final transport = _FakeTransport()
        ..handler = (_) async => HttpResponse(
          statusCode: 200,
          headers: const {},
          bodyBytes: utf8.encode(_sampleMenuJson),
        );
      final auth = _FakeAuth();
      final creds = _FakeCredentials();
      final repo = QuarkusMenuRepository(transport, auth, creds);

      final first = await repo.loadMenu();
      final second = await repo.loadMenu();
      expect(first.groups.length, 2);
      expect(second.groups.length, 2);
      expect(transport.requests.length, 1);
      expect(transport.requests.single.path, '/app/menu');

      repo.clearCache();
      await repo.loadMenu();
      expect(transport.requests.length, 2);
    });

    test('invalidates cache when active language changes', () async {
      var lang = 'en';
      final transport = _FakeTransport()
        ..handler = (_) async => HttpResponse(
          statusCode: 200,
          headers: const {},
          bodyBytes: utf8.encode(_sampleMenuJson),
        );
      final repo = QuarkusMenuRepository(
        transport,
        _FakeAuth(),
        _FakeCredentials(),
        resolveAcceptLanguage: () => lang,
      );

      await repo.loadMenu();
      await repo.loadMenu();
      expect(transport.requests.length, 1);

      lang = 'pt-BR';
      await repo.loadMenu();
      expect(transport.requests.length, 2);
    });

    test(
      'cancels in-flight menu response when active language changes',
      () async {
        var lang = 'en';
        final transport = _FakeTransport()
          ..handler = (_) async {
            lang = 'pt-BR';
            return HttpResponse(
              statusCode: 200,
              headers: const {},
              bodyBytes: utf8.encode(_sampleMenuJson),
            );
          };
        final repo = QuarkusMenuRepository(
          transport,
          _FakeAuth(),
          _FakeCredentials(),
          resolveAcceptLanguage: () => lang,
        );

        await expectLater(
          repo.loadMenu(),
          throwsA(isA<MenuCancelledFailure>()),
        );
      },
    );

    test('does not renew on 401 SESSION_REVOKED and clears cache', () async {
      final transport = _FakeTransport()
        ..handler = (_) async => throw const net.HttpFailure(
          401,
          errorCode: net.HttpFailure.sessionRevokedCode,
        );
      final auth = _FakeAuth();
      final repo = QuarkusMenuRepository(transport, auth, _FakeCredentials());

      await expectLater(
        repo.loadMenu(),
        throwsA(isA<MenuUnauthorizedFailure>()),
      );
      expect(auth.renewals, 0);
    });

    test('renews once on regular 401 and retries GET /app/menu', () async {
      var calls = 0;
      final auth = _FakeAuth();
      final creds = _FakeCredentials(accessToken: 'old');
      auth.renewResult = auth.session;
      auth.onRenew = () => creds.accessToken = 'new';
      final transport = _FakeTransport()
        ..handler = (_) async {
          calls++;
          if (calls == 1) {
            throw const net.HttpFailure(401);
          }
          return HttpResponse(
            statusCode: 200,
            headers: const {},
            bodyBytes: utf8.encode(_sampleMenuJson),
          );
        };
      final repo = QuarkusMenuRepository(transport, auth, creds);

      final catalog = await repo.loadMenu();
      expect(catalog.groups.length, 2);
      expect(auth.renewals, 1);
      expect(calls, 2);
    });

    test('maps 403 and 429 typed error codes', () async {
      final auth = _FakeAuth();
      final transport = _FakeTransport();
      final repo = QuarkusMenuRepository(transport, auth, _FakeCredentials());

      transport.handler = (_) async => throw const net.HttpFailure(
        403,
        errorCode: net.HttpFailure.featureDisabledCode,
      );
      await expectLater(
        repo.loadMenu(forceRefresh: true),
        throwsA(isA<MenuFeatureDisabledFailure>()),
      );

      transport.handler = (_) async => throw const net.HttpFailure(
        403,
        errorCode: net.HttpFailure.featureAccessDeniedCode,
      );
      await expectLater(
        repo.loadMenu(forceRefresh: true),
        throwsA(isA<MenuFeatureAccessDeniedFailure>()),
      );

      transport.handler = (_) async => throw const net.HttpFailure(
        429,
        retryAfter: Duration(seconds: 42),
        errorCode: net.HttpFailure.rateLimitExceededCode,
      );
      try {
        await repo.loadMenu(forceRefresh: true);
        fail('Expected MenuRateLimitedFailure');
      } on MenuRateLimitedFailure catch (error) {
        expect(error.retryAfter, const Duration(seconds: 42));
      }
    });
  });
}
