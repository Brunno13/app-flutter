import 'dart:io';

import 'package:app_flutter/app/bootstrap/bootstrap.dart';
import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';

import '../helpers/load_objectbox_library.dart';
import '../helpers/memory_secure_storage.dart';
import '../helpers/auth_api.dart';

class LockedMarker extends Fake implements File {
  @override
  Future<bool> exists() async => true;

  @override
  Future<File> delete({bool recursive = false}) async =>
      throw const FileSystemException();
}

class InvalidUtf8Transport implements HttpTransport {
  int requests = 0;
  @override
  Future<HttpResponse> send(HttpRequest r) async {
    requests++;
    return const HttpResponse(statusCode: 200, headers: {}, bodyBytes: [255]);
  }

  @override
  void dispose() {}
}

class DelayedStorage extends MemorySecureStorage {
  final start = Completer<void>(), end = Completer<void>();
  bool hold = false;
  @override
  Future<void> write(String k, String v) async {
    if (hold) {
      start.complete();
      await end.future;
    }
    await super.write(k, v);
  }
}

void main() {
  loadObjectBoxLibraryForTests();
  late FakeAuthApi api;
  late DelayedStorage storage;
  late AuthSessionRecordStore recordStore;
  late QuarkusAuthRepository repository;
  QuarkusAuthRepository buildRepository() => QuarkusAuthRepository(
    DioHttpTransport(baseUrl: Uri.parse(api.origin)),
    recordStore,
  );

  late DateTime now, absolute;
  setUp(() async {
    api = await FakeAuthApi.start();
    storage = DelayedStorage();

    recordStore = AuthSessionRecordStore(
      storage,
      environment: 'test',
      baseUrl: Uri.parse(api.origin),
    );
    repository = buildRepository();
    now = DateTime.now().toUtc();
    absolute = now.add(Duration(days: 30));
    api.refreshFallback = ScriptedResponse(
      200,
      body: loginBody(
        accessToken: rotatedAccessToken,
        refreshToken: rotatedRefreshToken,
        sessionExpiresAt: absolute,
      ),
    );
    api.sessionFallback = ScriptedResponse(
      200,
      body: identityBody(absolute: absolute),
    );
    api.loginResponse = ScriptedResponse(
      200,
      body: loginBody(sessionExpiresAt: absolute),
    );
  });
  tearDown(() async {
    repository.dispose();
    await api.stop();
  });
  Future<void> seed({bool expired = false}) => recordStore.save(
    seededRecord(
      accessIssuedAt: now.subtract(Duration(minutes: 16)),
      accessExpiresAt: expired
          ? now.subtract(Duration(minutes: 1))
          : now.add(Duration(minutes: 1)),
      refreshExpiresAt: now.add(Duration(days: 6)),
      sessionExpiresAt: absolute,
    ),
  );
  for (final code in [500, 403, 401]) {
    test('expired restore + $code', () async {
      await seed(expired: true);
      api.sessionFallback = ScriptedResponse(code);
      final outcome = await repository.restore();
      final c = SessionController(repository);
      await pumpEventQueue();

      expect(c.isAuthenticated, isFalse);
      expect(
        outcome,
        code == 401 ? RestoreOutcome.needsLogin : RestoreOutcome.unconfirmed,
      );
      expect(api.sessionCalls, 1);
      c.dispose();
      if (code == 401) {
        expect(api.refreshCalls, 1);
      } else {
        expect(repository.currentSession, isNull);
      }
    });
  }
  test('identity rate limit honors the validated retry delay', () async {
    api.queueSession(const ScriptedResponse(429, retryAfter: '7'));
    await expectLater(
      repository.login(email: 'test@example.org', password: 'fixture'),
      throwsA(
        isA<RateLimitedFailure>().having(
          (e) => e.retryAfter,
          'delay',
          const Duration(seconds: 7),
        ),
      ),
    );
    expect(repository.currentSession, isNull);
    expect(storage.values, isEmpty);
    expect(api.refreshCalls, 0);
  });

  test('restore is idempotent for an active in-memory session', () async {
    final active = await repository.login(
      email: 'test@example.org',
      password: 'fixture',
    );
    expect(await repository.restore(), RestoreOutcome.restored);
    expect(repository.currentSession, same(active));
    expect(api.sessionCalls, 1);
  });

  test('the absolute deadline caps a longer nominal access window', () {
    final limit = now.add(const Duration(seconds: 30));
    final saved = seededRecord(
      accessIssuedAt: now,
      accessExpiresAt: now.add(const Duration(minutes: 15)),
      refreshExpiresAt: limit,
      sessionExpiresAt: limit,
    );
    final record = AuthSessionRecord.tryDecode(saved.encode())!;
    expect(record.accessActiveAt(now), isTrue);
    expect(record.accessActiveAt(limit), isFalse);
    expect(record.toSession().isActiveAt(limit), isFalse);
    expect(record.toSession().isRenewableAt(limit), isFalse);
  });

  test(
    'a failed marker removal blocks the saved pair and fails login',
    () async {
      final store = AuthSessionRecordStore(
        storage,
        environment: 'test',
        baseUrl: Uri.parse(api.origin),
        invalidationDirectory: Directory.systemTemp,
      );
      final repo = QuarkusAuthRepository(
        DioHttpTransport(baseUrl: Uri.parse(api.origin)),
        store,
      );
      addTearDown(repo.dispose);
      await IOOverrides.runZoned(() async {
        await expectLater(
          repo.login(email: 'test@example.org', password: 'fixture'),
          throwsA(isA<SecureStorageFailure>()),
        );
        expect(storage.values, isNotEmpty);
        expect(repo.currentSession, isNull);
        expect(await store.load(), isNull);
      }, createFile: (_) => LockedMarker());
    },
  );

  for (final code in [204, 500]) {
    for (final failed in [true, false]) {
      test('logout HTTP $code with local cleanup failure $failed', () async {
        await repository.login(email: 'test@example.org', password: 'fixture');
        if (failed) {
          storage.deleteError = StateError('delete');
          storage.writeError = StateError('write');
        }
        api.logoutResponse = ScriptedResponse(code);
        final result = repository.logout();
        expect(repository.currentSession, isNull);
        final outcome = await result;
        expect(
          outcome.remote,
          code == 204 ? Revocation.confirmed : Revocation.unconfirmed,
        );
        expect(
          outcome.local,
          failed ? LocalCleanup.failed : LocalCleanup.cleared,
        );
        expect(api.logoutCalls, 1);
      });
    }
  }

  for (final scenario in [
    'offline',
    'empty',
    'valid',
    'expired',
    'unavailable',
    'corrupt',
  ]) {
    test('bootstrap resolves $scenario before constructing the app', () async {
      final container = GetIt.asNewInstance()
        ..registerSingleton(ThemeViewModel())
        ..registerSingleton(AccountDisplayName());
      addTearDown(() => container.reset());
      if (scenario != 'offline') {
        container.registerSingleton<AuthRepository>(repository);
      }
      if (scenario != 'offline' && scenario != 'empty') {
        await seed(expired: scenario == 'expired');
      }
      if (scenario == 'unavailable') {
        api.queueSession(const ScriptedResponse(500));
      }
      if (scenario == 'corrupt') storage.values.updateAll((_, _) => 'invalid');
      // Hydrating locally must not block prepareApp() on network I/O.
      if (scenario == 'valid') storage.hold = true;
      final app = await prepareApp(container);
      final controller = app.session;
      if (controller != null) addTearDown(controller.dispose);
      if (storage.hold) {
        // Background remote confirmation saves after prepareApp() returned.
        await storage.start.future;
        expect(repository.currentSession, isNotNull);
        storage.end.complete();
      }
      if (scenario == 'valid' ||
          scenario == 'expired' ||
          scenario == 'unavailable') {
        await repository.restore();
      }
      await Future<void>.delayed(Duration.zero);
      expect(controller == null, scenario == 'offline');
      expect(
        controller?.isAuthenticated ?? false,
        scenario == 'valid' ||
            scenario == 'expired' ||
            scenario == 'unavailable',
      );
      expect(api.refreshCalls, scenario == 'expired' ? 1 : 0);
      if (scenario == 'corrupt') expect(storage.values, isEmpty);
    });
  }

  test('an open notes view model remains writable across rotation', () async {
    final directory = Directory.systemTemp.createTempSync();
    final c = GetIt.asNewInstance();
    addTearDown(() async {
      await c.reset();
      directory.deleteSync(recursive: true);
    });
    await configureDependencies(
      c,
      environment: AppEnvironment.staging,
      apiBaseUrl: api.origin,
      secureStorage: storage,
      objectBoxDirectory: directory.path,
    );
    final auth = c<AuthRepository>();
    await auth.login(email: 'test@example.org', password: 'fixture');
    final notes = c<NotesViewModel>();
    addTearDown(notes.dispose);
    await notes.addNote(title: 'before', body: '');
    expect(notes.writeFailed, false);
    expect(await auth.renew(), RenewalOutcome.renewed);
    await notes.addNote(title: 'after', body: '');
    expect(notes.writeFailed, isFalse);
    expect(await c<NotesRepository>().watchNotes().first, hasLength(2));
  });
  test('logout with deletion failure', () async {
    await repository.login(email: 'test@example.org', password: 'fixture');
    storage.deleteError = StateError('delete');
    api.logoutResponse = ScriptedResponse(500);
    final out = await repository.logout();
    storage.deleteError = null;
    expect(out, LogoutOutcome.unconfirmed);
    final nextStart = buildRepository();
    addTearDown(nextStart.dispose);
    expect(await nextStart.restore(), RestoreOutcome.needsLogin);
  });
  test('logout during confirmation', () async {
    await seed();
    storage.hold = true;
    final result = repository.restore();
    await storage.start.future;
    final closing = repository.logout();
    storage.end.complete();
    final out = await closing;
    expect(out, LogoutOutcome.revoked);
    expect(await result, RestoreOutcome.needsLogin);
    expect(await recordStore.load(), isNull);
    expect(repository.currentSession, isNull);
  });
  test('invalid UTF-8 during identity verification fails closed', () async {
    await seed();
    final bad = InvalidUtf8Transport();
    final c = QuarkusAuthRepository(bad, recordStore);
    addTearDown(c.dispose);
    expect(await c.restore(), isNot(RestoreOutcome.restored));
  });
  test('invalid UTF-8 on refresh', () async {
    final bad = InvalidUtf8Transport();
    await repository.login(email: 'test@example.org', password: 'fixture');
    final restarted = QuarkusAuthRepository(bad, recordStore);
    addTearDown(restarted.dispose);
    await seed(expired: true);
    expect(await restarted.restore(), RestoreOutcome.needsLogin);
    expect(storage.values, isEmpty);
    final nextStart = buildRepository();
    addTearDown(nextStart.dispose);
    await nextStart.restore();
    expect(api.refreshCalls, 0);
  });
  test('login cannot publish a mismatched server identity', () async {
    api.sessionFallback = ScriptedResponse(
      200,
      body: identityBody(
        absolute: absolute,
        userId: '11111111-1111-4111-8111-111111111111',
      ),
    );
    await expectLater(
      repository.login(email: 'test@example.org', password: 'fixture'),
      throwsA(isA<UnexpectedResponseFailure>()),
    );
    expect(repository.currentSession, isNull);
    expect(await recordStore.load(), isNull);
  });
  test(
    'a refresh cannot start when neither delete nor overwrite works',
    () async {
      await seed(expired: true);
      storage.deleteError = StateError('delete');
      storage.writeError = StateError('write');
      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(api.refreshCalls, 0);
      expect(repository.currentSession, isNull);
    },
  );

  test('absolute expiry', () async {
    final past = now.subtract(Duration(seconds: 5));
    api.loginResponse = ScriptedResponse(
      200,
      body: loginBody(sessionExpiresAt: past, refreshExpiresAt: past),
    );
    await expectLater(
      repository.login(email: 'test@example.org', password: 'fixture'),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('rejects a rotation that extends the absolute deadline', () async {
    await repository.login(email: 'test@example.org', password: 'fixture');
    api.refreshFallback = ScriptedResponse(
      200,
      body: loginBody(
        accessToken: rotatedAccessToken,
        refreshToken: rotatedRefreshToken,
        sessionExpiresAt: absolute.add(Duration(days: 1)),
      ),
    );
    final next = await repository.renew();
    expect(next, RenewalOutcome.ended);
    expect(repository.currentSession, isNull);
    expect(await recordStore.load(), isNull);
  });
  test(
    'concurrent restores share one 401, one exchange and one retry',
    () async {
      await seed();
      api.queueSession(const ScriptedResponse(401));
      api.queueSession(
        ScriptedResponse(200, body: identityBody(absolute: absolute)),
      );
      api.refreshFallback = ScriptedResponse(
        200,
        body: loginBody(
          accessToken: rotatedAccessToken,
          refreshToken: rotatedRefreshToken,
          sessionExpiresAt: absolute,
        ),
        delay: Duration(milliseconds: 80),
      );
      final out = await Future.wait([
        repository.restore(),
        repository.restore(),
      ]);
      expect(api.refreshCalls, 1);
      expect(api.sessionCalls, 2);
      expect(out, everyElement(RestoreOutcome.restored));
    },
  );
  test('single use token after failure to delete', () async {
    await seed(expired: true);
    storage.deleteError = StateError('delete');
    api.refreshFallback = ScriptedResponse(500);
    await repository.restore();
    final nextStart = buildRepository();
    addTearDown(nextStart.dispose);
    await nextStart.restore();
    final requests = api.server.requests
        .where((r) => r.uri.path == '/auth/refresh')
        .toList();
    expect(requests.length, 1);
    expect(await recordStore.load(), isNull);
  });

  test(
    'a local block survives an unavailable secure store at logout',
    () async {
      final directory = Directory.systemTemp.createTempSync();
      addTearDown(() => directory.deleteSync(recursive: true));
      AuthSessionRecordStore store() => AuthSessionRecordStore(
        storage,
        environment: 'test',
        baseUrl: Uri.parse(api.origin),
        invalidationDirectory: directory,
      );
      recordStore = store();
      final repo = buildRepository();
      addTearDown(repo.dispose);
      await repo.login(email: 'test@example.org', password: 'fixture');
      storage.deleteError = StateError('delete');
      storage.writeError = StateError('write');
      api.logoutResponse = const ScriptedResponse(500);

      expect(
        await repo.logout(),
        const LogoutOutcome(Revocation.unconfirmed, LocalCleanup.blocked),
      );
      storage.deleteError = null;
      storage.writeError = null;
      expect(storage.values, isNotEmpty);
      expect(await store().load(), isNull);
      await repo.login(email: 'test@example.org', password: 'fixture');
      expect(await store().load(), isNotNull);
    },
  );
}
