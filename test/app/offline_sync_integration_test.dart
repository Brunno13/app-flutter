import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/features/sync/data/persistence/sync_state_entity.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_connectivity.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../helpers/auth_api.dart';
import '../helpers/load_objectbox_library.dart';
import '../helpers/loopback_server.dart';
import '../helpers/memory_secure_storage.dart';
import '../helpers/offline_catalog_fixtures.dart';

class _StubConnectivity implements NetworkConnectivity {
  final _changes = StreamController<Set<NetworkInterfaceType>>.broadcast();

  @override
  Future<Set<NetworkInterfaceType>> currentInterfaces() async => {
    NetworkInterfaceType.wifi,
  };

  @override
  Stream<Set<NetworkInterfaceType>> get onInterfacesChanged => _changes.stream;

  Future<void> close() => _changes.close();
}

class _PendingFeatureModule implements SyncModule {
  _PendingFeatureModule({required this.pending});

  bool pending;
  int syncCalls = 0;

  @override
  String get id => 'tasks';

  @override
  bool get featured => false;

  @override
  String get iconSlug => 'tasks';

  @override
  String? get title => 'Tasks';

  @override
  String? get scope => null;

  @override
  bool hasPendingChanges(SessionGeneration session) => pending;

  @override
  Stream<bool> watchPendingChanges(SessionGeneration session) =>
      const Stream.empty();

  @override
  Future<void> sync(SessionRequestScope execution) async {
    syncCalls++;
    throw const SyncServerFailure();
  }
}

void main() {
  setUpAll(loadObjectBoxLibraryForTests);

  test('wires SyncRepository with DI, bypasses security routes and clears ObjectBox sync state on logout and 401 SESSION_REVOKED', () async {
    final tempDir = Directory.systemTemp.createTempSync('aft39-di-');
    final invDir = Directory.systemTemp.createTempSync('aft39-inv-');
    addTearDown(() async {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      if (invDir.existsSync()) invDir.deleteSync(recursive: true);
    });
    final absolute = DateTime.now().toUtc().add(const Duration(days: 30));
    var revokeNext = false;
    final server = await LoopbackServer.start(
      handler: (request) async {
        switch (request.uri.path) {
          case '/auth/login':
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(loginBody(sessionExpiresAt: absolute));
          case '/auth/session':
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(identityBody(absolute: absolute));
          case '/auth/sessions':
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(
              jsonEncode({
                'sessions': [
                  {
                    'id': sessionIdFixture,
                    'current': true,
                    'userAgent': 'Test Device',
                    'ipAddress': '127.0.0.1',
                    'createdAt': '2026-12-30T12:00:00.000Z',
                    'lastUsedAt': '2026-12-30T12:00:00.000Z',
                    'expiresAt': '2027-01-30T12:00:00.000Z',
                  },
                ],
              }),
            );
          case '/auth/logout':
            request.response.statusCode = 204;
          case '/app/menu':
            if (revokeNext) {
              request.response.statusCode = 401;
              request.response.headers.contentType = ContentType.json;
              request.response.write(
                '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED"}',
              );
            } else {
              request.response.statusCode = 200;
              request.response.headers.contentType = ContentType.json;
              request.response.write(menuFixtureJson('Tarefas'));
            }
          case '/app/home':
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(homeFixtureJson('Tarefas'));
          case '/profile/me':
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(
              jsonEncode({
                'id': userIdFixture,
                'name': 'Test User',
                'email': 'tester@example.org',
                'avatar': null,
              }),
            );
          case '/status':
            request.response.statusCode = 200;
          default:
            request.response.statusCode = 404;
        }
        await request.response.close();
      },
    );
    addTearDown(server.stop);

    final container = GetIt.asNewInstance();
    final connectivity = _StubConnectivity();
    final pendingTasks = _PendingFeatureModule(pending: true);
    addTearDown(connectivity.close);
    addTearDown(container.reset);

    await configureDependencies(
      container,
      environment: AppEnvironment.staging,
      apiBaseUrl: server.origin,
      objectBoxDirectory: tempDir.path,
      invalidationDirectory: invDir,
      secureStorage: MemorySecureStorage(),
      connectivity: connectivity,
      extraSyncModules: [pendingTasks],
    );

    final authRepo = container<AuthRepository>();
    final syncRepo = container<SyncRepository>();
    final securityRepo = container<SecurityAccountRepository>();
    final transport = container<HttpTransport>();
    final store = container<Store>();

    await authRepo.login(
      email: 'tester@example.org',
      password: 'fixture-password-123',
    );
    expect(syncRepo.pendingModulesCount, 1);

    // Syncing the primary app_config module updates ObjectBox timestamp even
    // while the extra pending module has not synced yet.
    syncRepo.setForeground(true);
    final primaryResult = await syncRepo.syncModule(appConfigSyncModuleId);
    expect(primaryResult.succeeded, isTrue);
    expect(store.box<SyncStateEntity>().count(), 1);

    // Request tagged with the failing module triggers sync-before-request and
    // is blocked with 500 to preserve causal consistency.
    await expectLater(
      transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/tasks',
          syncModuleId: 'tasks',
        ),
      ),
      throwsA(isA<HttpFailure>().having((e) => e.statusCode, 'status', 500)),
    );
    expect(pendingTasks.syncCalls, 1);

    // Strictly online security route bypasses pending syncs completely.
    final sessions = await securityRepo.listSessions();
    expect(sessions, hasLength(1));

    // Logout clears SyncStateEntity rows in ObjectBox.
    await authRepo.logout();
    expect(store.box<SyncStateEntity>().count(), 0);

    // Re-login, stamp sync state, and trigger 401 SESSION_REVOKED.
    pendingTasks.pending = false;
    await authRepo.login(
      email: 'tester@example.org',
      password: 'fixture-password-123',
    );
    syncRepo.recordModuleSynced(appConfigSyncModuleId);
    expect(store.box<SyncStateEntity>().count(), 1);

    revokeNext = true;
    await expectLater(
      container<MenuRepository>().loadMenu(forceRefresh: true),
      throwsA(isA<MenuUnauthorizedFailure>()),
    );
    expect(authRepo.currentSession, isNull);
    expect(store.box<SyncStateEntity>().count(), 0);
    expect(container<HomeRepository>(), isNotNull);
  });
}
