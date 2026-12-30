import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/data/mappers/home_response_mapper.dart';
import 'package:app_flutter/features/home/data/repositories/home_call_credentials.dart';
import 'package:app_flutter/features/home/data/repositories/quarkus_home_repository.dart';
import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:flutter_test/flutter_test.dart';

class _FakeCredentials implements HomeCallCredentials {
  @override
  String? accessToken = 'token-1';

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

  @override
  AuthSession? get currentSession => session;

  @override
  Stream<AuthSession?> watchSession() => const Stream.empty();

  @override
  Future<RenewalOutcome> renew() async {
    renewals++;
    return session == null ? RenewalOutcome.ended : RenewalOutcome.renewed;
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

const String _sampleFeedJson = '''
{
  "generatedAt": "2026-12-27T21:00:00Z",
  "widgets": [
    {
      "featureId": "tasks",
      "title": "Tasks",
      "icon": "tasks",
      "actionLabel": "View all",
      "order": 9,
      "minAppVersion": "1.0.0",
      "status": "OK",
      "schemaVersion": 1,
      "badgeCount": 3,
      "badgeTone": "primary",
      "updatedAt": "2026-12-27T21:00:00Z",
      "summary": {"nextTitle": "Review"}
    },
    {
      "featureId": "reports",
      "title": "Reports",
      "icon": "chart",
      "actionLabel": "Details",
      "order": 1,
      "minAppVersion": "2.0.0",
      "status": "UNAVAILABLE",
      "schemaVersion": null,
      "badgeCount": null,
      "badgeTone": null,
      "updatedAt": null,
      "summary": null
    }
  ]
}
''';

const String _sampleReportsOkJson = '''
{
  "featureId": "reports",
  "title": "Reports",
  "icon": "chart",
  "actionLabel": "Details",
  "order": 1,
  "minAppVersion": "2.0.0",
  "status": "OK",
  "schemaVersion": 1,
  "badgeCount": 2,
  "badgeTone": "success",
  "updatedAt": "2026-12-27T21:05:00Z",
  "summary": {"total": 2}
}
''';

void main() {
  test('accepts an OK widget with no data or schema version', () {
    final widget = HomeResponseMapper.parseWidget(
      '{"featureId":"tasks","title":"Tasks","order":1,"status":"OK","schemaVersion":null,"summary":null}',
    );
    expect(widget.status, HomeWidgetStatus.ok);
    expect(widget.schemaVersion, isNull);
    expect(widget.summary, isNull);
  });

  test('HomeResponseMapper preserves order and parses OK/UNAVAILABLE', () {
    final feed = HomeResponseMapper.parseFeed(_sampleFeedJson);
    expect(feed.widgets.map((w) => w.featureId).toList(), ['tasks', 'reports']);
    expect(feed.widgets[0].status, HomeWidgetStatus.ok);
    expect(feed.widgets[0].summary, {'nextTitle': 'Review'});
    expect(feed.widgets[1].status, HomeWidgetStatus.unavailable);
    expect(feed.widgets[1].summary, isNull);
    expect(feed.widgets[1].schemaVersion, isNull);
  });

  test(
    'QuarkusHomeRepository loads feed, retries widget and updates cache',
    () async {
      final transport = _FakeTransport();
      transport.handler = (req) async {
        if (req.path == '/app/home') {
          return HttpResponse(
            statusCode: 200,
            headers: const {},
            bodyBytes: utf8.encode(_sampleFeedJson),
          );
        }
        expect(req.path, '/app/home/reports');
        return HttpResponse(
          statusCode: 200,
          headers: const {},
          bodyBytes: utf8.encode(_sampleReportsOkJson),
        );
      };
      final repo = QuarkusHomeRepository(
        transport,
        _FakeAuth(),
        _FakeCredentials(),
      );

      final feed = await repo.loadHome();
      expect(feed.widgets[1].status, HomeWidgetStatus.unavailable);

      final refreshed = await repo.loadWidget('reports');
      expect(refreshed.status, HomeWidgetStatus.ok);

      final cachedAgain = await repo.loadHome();
      expect(cachedAgain.widgets[1].status, HomeWidgetStatus.ok);
      expect(transport.requests.length, 2);
    },
  );

  test(
    'QuarkusHomeRepository handles 401 revoked, 403, 404, 429 and bad slug',
    () async {
      final auth = _FakeAuth();
      final transport = _FakeTransport();
      final repo = QuarkusHomeRepository(transport, auth, _FakeCredentials());

      await expectLater(
        repo.loadWidget('../evil'),
        throwsA(isA<HomeUnexpectedFailure>()),
      );

      transport.handler = (_) async => throw const net.HttpFailure(
        401,
        errorCode: net.HttpFailure.sessionRevokedCode,
      );
      await expectLater(
        repo.loadHome(forceRefresh: true),
        throwsA(isA<HomeUnauthorizedFailure>()),
      );
      expect(auth.renewals, 0);

      transport.handler = (_) async => throw const net.HttpFailure(
        403,
        errorCode: net.HttpFailure.featureAccessDeniedCode,
      );
      await expectLater(
        repo.loadWidget('tasks'),
        throwsA(isA<HomeFeatureAccessDeniedFailure>()),
      );

      transport.handler = (_) async => throw const net.HttpFailure(404);
      await expectLater(
        repo.loadWidget('tasks'),
        throwsA(isA<HomeNotFoundFailure>()),
      );

      transport.handler = (_) async => throw const net.HttpFailure(
        429,
        retryAfter: Duration(seconds: 15),
        errorCode: net.HttpFailure.rateLimitExceededCode,
      );
      await expectLater(
        repo.loadHome(forceRefresh: true),
        throwsA(isA<HomeRateLimitedFailure>()),
      );
    },
  );

  test(
    'invalidates cache and cancels stale home responses on language change',
    () async {
      var lang = 'en';
      final transport = _FakeTransport()
        ..handler = (_) async => HttpResponse(
          statusCode: 200,
          headers: const {},
          bodyBytes: utf8.encode(_sampleFeedJson),
        );
      final repo = QuarkusHomeRepository(
        transport,
        _FakeAuth(),
        _FakeCredentials(),
        resolveAcceptLanguage: () => lang,
      );

      await repo.loadHome();
      await repo.loadHome();
      expect(transport.requests.length, 1);

      lang = 'pt-BR';
      await repo.loadHome();
      expect(transport.requests.length, 2);

      transport.handler = (_) async {
        lang = 'en';
        return HttpResponse(
          statusCode: 200,
          headers: const {},
          bodyBytes: utf8.encode(_sampleFeedJson),
        );
      };
      await expectLater(
        repo.loadHome(forceRefresh: true),
        throwsA(isA<HomeCancelledFailure>()),
      );
    },
  );
}
