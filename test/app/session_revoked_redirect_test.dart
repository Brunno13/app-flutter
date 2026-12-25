import 'dart:io';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../helpers/auth_api.dart';
import '../helpers/load_objectbox_library.dart';
import '../helpers/loopback_server.dart';
import '../helpers/memory_secure_storage.dart';

class _InMemoryAuthTransport implements HttpTransport {
  _InMemoryAuthTransport(this._sessionExpires);

  final DateTime _sessionExpires;

  @override
  Future<HttpResponse> send(HttpRequest request) async {
    if (request.path == '/auth/login') {
      return HttpResponse(
        statusCode: 200,
        headers: const {},
        bodyBytes: loginBody(sessionExpiresAt: _sessionExpires).codeUnits,
      );
    }
    if (request.path == '/auth/session') {
      return HttpResponse(
        statusCode: 200,
        headers: const {},
        bodyBytes: identityBody(absolute: _sessionExpires).codeUnits,
      );
    }
    return const HttpResponse(statusCode: 404, headers: {}, bodyBytes: []);
  }

  @override
  void dispose() {}
}

void main() {
  loadObjectBoxLibraryForTests();

  test('DI wiring clears SecureStorage, ObjectBox and SessionController on 401 SESSION_REVOKED from PUT /profile/me', () async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    final storage = MemorySecureStorage();
    final container = GetIt.asNewInstance();
    final objectBoxDir = await Directory.systemTemp.createTemp(
      'aft31_session_revoked_',
    );
    final now = DateTime.now().toUtc();
    final sessionExpires = now.add(const Duration(days: 30));
    var refreshCalls = 0;
    var logoutCalls = 0;
    var profilePutCalls = 0;

    final server = await LoopbackServer.start(
      handler: (request) async {
        final path = request.uri.path;
        if (path == '/auth/login' && request.method == 'POST') {
          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.json;
          request.response.write(loginBody(sessionExpiresAt: sessionExpires));
        } else if (path == '/auth/session' && request.method == 'GET') {
          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.json;
          request.response.write(identityBody(absolute: sessionExpires));
        } else if (path == '/auth/refresh') {
          refreshCalls++;
          request.response.statusCode = 401;
        } else if (path == '/auth/logout') {
          logoutCalls++;
          request.response.statusCode = 204;
        } else if (path == '/profile/me' && request.method == 'PUT') {
          profilePutCalls++;
          request.response.statusCode = 401;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED","detail":"Session is no longer active"}',
          );
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    addTearDown(() async {
      await container.reset();
      if (objectBoxDir.existsSync()) {
        await objectBoxDir.delete(recursive: true);
      }
    });

    await configureDependencies(
      container,
      environment: AppEnvironment.staging,
      apiBaseUrl: server.origin,
      objectBoxDirectory: objectBoxDir.path,
      secureStorage: storage,
    );

    final auth = container<AuthRepository>();
    final sessionController = SessionController(auth);
    addTearDown(sessionController.dispose);

    await auth.login(email: 'tester@example.org', password: 'fixture-password');
    await Future<void>.delayed(Duration.zero);
    expect(auth.currentSession, isNotNull);
    expect(sessionController.isAuthenticated, isTrue);
    expect(storage.values, isNotEmpty);

    // Reproduce the revoked-session bug: another device revoked this session,
    // and the user tries to update their profile name.
    final profileRepo = container<ProfileRepository>();
    await expectLater(
      profileRepo.updateName('Updated Name'),
      throwsA(isA<UnauthorizedFailure>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(profilePutCalls, 1);
    expect(refreshCalls, 0);
    expect(logoutCalls, 0);
    expect(auth.currentSession, isNull);
    expect(sessionController.isAuthenticated, isFalse);
    expect(storage.values, isEmpty);
  });

  testWidgets(
    'App redirects immediately from HomeView to LoginView when handleSessionRevoked fires',
    (tester) async {
      final storage = MemorySecureStorage();
      final sessionExpires = DateTime.now().toUtc().add(
        const Duration(days: 30),
      );
      final auth = QuarkusAuthRepository(
        _InMemoryAuthTransport(sessionExpires),
        AuthSessionRecordStore(
          storage,
          environment: 'test',
          baseUrl: Uri.parse('http://127.0.0.1:8080'),
        ),
      );
      addTearDown(auth.dispose);

      await auth.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      final sessionController = SessionController(auth);
      addTearDown(sessionController.dispose);
      final themeViewModel = ThemeViewModel();

      await tester.pumpWidget(
        App(
          themeViewModel: themeViewModel,
          session: sessionController,
          createAuthViewModel: () => AuthViewModel(auth),
          createProfileViewModel: () => throw UnimplementedError(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeView), findsOneWidget);
      expect(find.byType(LoginView), findsNothing);

      await auth.handleSessionRevoked(bearerToken: auth.sameApiAccessToken);
      await tester.pumpAndSettle();

      expect(auth.currentSession, isNull);
      expect(storage.values, isEmpty);
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(HomeView), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
