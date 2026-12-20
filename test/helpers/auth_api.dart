import 'dart:convert';
import 'dart:io';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';

import 'loopback_server.dart';

const userIdFixture = 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55';
const accessTokenFixture = 'opaque-fixture-access-token';
const refreshTokenFixture = 'fixture-refresh-token-0123456789abcdef';
const rotatedAccessToken = 'rotated-fixture-access-token-2';
const rotatedRefreshToken = 'rotated-fixture-refresh-token-0123456789';
const sessionIdFixture = '22222222-2222-4222-8222-222222222222';

/// The authorization scheme and the persisted-record key prefix, spelled
/// out as constants so every assertion builds its value from them.
const bearerScheme = 'Bearer';
const sessionKeyPrefix = 'auth-session';

/// A scripted response of [FakeAuthApi].
class ScriptedResponse {
  const ScriptedResponse(
    this.status, {
    this.body = '{}',
    this.delay = Duration.zero,
    this.retryAfter,
  });

  final int status;
  final String body;
  final Duration delay;
  final String? retryAfter;
}

/// A loopback API simulating the four published authentication routes with
/// per-call scripting and request counters.
class FakeAuthApi {
  FakeAuthApi._(this._server);

  final LoopbackServer _server;

  int loginCalls = 0;
  int refreshCalls = 0;
  int sessionCalls = 0;
  int logoutCalls = 0;

  /// Response of `/auth/login`; the default answers a fresh valid payload.
  ScriptedResponse? loginResponse;

  /// Response of `/auth/logout`; the default confirms the revocation.
  ScriptedResponse logoutResponse = const ScriptedResponse(204);

  /// Fallback once the session queue is exhausted.
  ScriptedResponse sessionFallback = const ScriptedResponse(500);

  /// Fallback once the refresh queue is exhausted.
  ScriptedResponse refreshFallback = const ScriptedResponse(500);

  final _sessionQueue = <ScriptedResponse>[];
  final _refreshQueue = <ScriptedResponse>[];

  static Future<FakeAuthApi> start() async {
    late FakeAuthApi instance;
    final server = await LoopbackServer.start(
      handler: (request) async {
        final ScriptedResponse response;
        switch (request.uri.path) {
          case '/auth/login':
            instance.loginCalls++;
            // The default body is computed per request with fresh deadlines.
            final absolute = DateTime.now().toUtc().add(
              const Duration(days: 30),
            );
            response =
                instance.loginResponse ??
                ScriptedResponse(
                  200,
                  body: loginBody(sessionExpiresAt: absolute),
                );
            if (instance.loginResponse == null) {
              instance.sessionFallback = ScriptedResponse(
                200,
                body: identityBody(absolute: absolute),
              );
            }
          case '/auth/refresh':
            instance.refreshCalls++;
            response = instance._next(
              instance._refreshQueue,
              instance.refreshFallback,
            );
          case '/auth/session':
            instance.sessionCalls++;
            response = instance._next(
              instance._sessionQueue,
              instance.sessionFallback,
            );
          case '/auth/logout':
            instance.logoutCalls++;
            response = instance.logoutResponse;
          default:
            response = const ScriptedResponse(404);
        }
        if (response.delay > Duration.zero) {
          await Future<void>.delayed(response.delay);
        }
        request.response.statusCode = response.status;
        if (response.retryAfter != null) {
          request.response.headers.set('retry-after', response.retryAfter!);
        }
        if (response.status != 204 && response.body.isNotEmpty) {
          request.response.headers.contentType = ContentType.json;
          request.response.write(response.body);
        }
        await request.response.close();
      },
    );
    instance = FakeAuthApi._(server);
    return instance;
  }

  LoopbackServer get server => _server;

  String get origin => _server.origin;

  Future<void> stop() => _server.stop();

  void queueSession(ScriptedResponse response) => _sessionQueue.add(response);

  void queueRefresh(ScriptedResponse response) => _refreshQueue.add(response);

  ScriptedResponse _next(
    List<ScriptedResponse> queue,
    ScriptedResponse fallback,
  ) {
    if (queue.isEmpty) return fallback;
    if (queue.length == 1) return queue.first; // repeat the last script
    return queue.removeAt(0);
  }
}

/// The published login/refresh payload with fresh deadlines by default.
String loginBody({
  String accessToken = accessTokenFixture,
  int expiresIn = 900,
  String refreshToken = refreshTokenFixture,
  DateTime? refreshExpiresAt,
  DateTime? sessionExpiresAt,
  String userId = userIdFixture,
}) {
  final now = DateTime.now().toUtc();
  return jsonEncode({
    'accessToken': accessToken,
    'tokenType': 'Bearer',
    'expiresIn': expiresIn,
    'refreshToken': refreshToken,
    'refreshTokenExpiresAt':
        (refreshExpiresAt ?? now.add(const Duration(days: 7)))
            .toIso8601String(),
    'sessionExpiresAt': (sessionExpiresAt ?? now.add(const Duration(days: 30)))
        .toIso8601String(),
    'user': {
      'id': userId,
      'name': 'Test User',
      'email': 'tester@example.org',
      'roles': ['USER'],
    },
  });
}

/// The `GET /auth/session` identity payload.
String identityBody({
  String userId = userIdFixture,
  required DateTime absolute,
  String sessionId = sessionIdFixture,
}) => jsonEncode({
  'user': {
    'id': userId,
    'name': 'Test User',
    'email': 'tester@example.org',
    'roles': ['USER'],
  },
  'sessionId': sessionId,
  'expiresAt': absolute.toIso8601String(),
});

/// A record already present in secure storage, as a previous start left it.
AuthSessionRecord seededRecord({
  required DateTime accessIssuedAt,
  required DateTime accessExpiresAt,
  required DateTime refreshExpiresAt,
  required DateTime sessionExpiresAt,
  String accessToken = 'seeded-fixture-access-token',
  String refreshToken = 'seeded-fixture-refresh-token-0123456789',
  String? sessionId,
  String userId = userIdFixture,
}) => AuthSessionRecord(
  user: AuthUser(
    id: userId,
    name: 'Test User',
    email: 'tester@example.org',
    roles: const ['USER'],
  ),
  sessionId: sessionId,
  accessToken: accessToken,
  refreshToken: refreshToken,
  accessIssuedAt: accessIssuedAt,
  accessExpiresAt: accessExpiresAt,
  refreshExpiresAt: refreshExpiresAt,
  sessionExpiresAt: sessionExpiresAt,
);
