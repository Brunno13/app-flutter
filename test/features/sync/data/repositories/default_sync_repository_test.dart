import 'dart:async';
import 'dart:io';

import 'package:app_flutter/features/sync/data/persistence/sync_state_store.dart';
import 'package:app_flutter/features/sync/data/repositories/default_sync_repository.dart';
import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';
import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/features/sync/domain/repositories/sync_module.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/data/network/http_server_reachability.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:app_flutter/shared/domain/network/session_generation.dart';
import 'package:app_flutter/shared/domain/network/session_request_scope.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/load_objectbox_library.dart';
import '../../../../helpers/loopback_server.dart';

SessionGeneration _generation([
  String user = 'user-1',
  String sid = 'session-1',
]) => SessionGeneration.capture(user, sid, user)!;

class _FakeSyncModule implements SyncModule {
  _FakeSyncModule({
    required this.id,
    this.featured = false,
    this.iconSlug = 'tasks',
    bool initialPending = false,
  }) : _pending = initialPending;

  @override
  final String id;
  @override
  final bool featured;
  @override
  final String iconSlug;
  @override
  String? get title => null;
  @override
  String? get scope => null;

  bool _pending;
  int syncCalls = 0;
  Future<void> Function()? onSync;
  bool Function(SessionGeneration)? pendingFor;
  Future<void> Function(SessionRequestScope)? runScoped;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  void setPending(bool value) {
    _pending = value;
    _changes.add(value);
  }

  @override
  bool hasPendingChanges(SessionGeneration session) =>
      pendingFor?.call(session) ?? _pending;

  @override
  Stream<bool> watchPendingChanges(SessionGeneration session) =>
      _changes.stream.map((_) => hasPendingChanges(session));

  @override
  Future<void> sync(SessionRequestScope execution) {
    syncCalls++;
    final scoped = runScoped;
    if (scoped != null) return scoped(execution);
    final handler = onSync;
    if (handler != null) return handler();
    setPending(false);
    return Future.value();
  }

  Future<void> close() => _changes.close();
}

class _FakeReachability implements ApiReachability {
  ReachabilityState _state = ReachabilityState.online;
  final StreamController<ReachabilityState> _states =
      StreamController<ReachabilityState>.broadcast();
  final StreamController<bool> _probes = StreamController<bool>.broadcast();

  void emitState(ReachabilityState next) {
    _state = next;
    _states.add(next);
  }

  void emitProbeSuccess({required bool wasOffline}) {
    _state = ReachabilityState.online;
    _probes.add(wasOffline);
  }

  @override
  ReachabilityState get state => _state;

  @override
  bool get isOffline => _state == ReachabilityState.offline;

  @override
  Stream<ReachabilityState> watchState() async* {
    yield _state;
    yield* _states.stream;
  }

  @override
  Stream<bool> get onProbeSucceeded => _probes.stream;

  @override
  Future<bool> check({bool force = false}) async =>
      _state != ReachabilityState.offline;

  @override
  void setForeground(bool isForeground) {}

  @override
  void setPendingWork(bool hasPending) {}

  @override
  void reportReachable() => emitState(ReachabilityState.online);

  @override
  void reportUnreachable() => emitState(ReachabilityState.offline);

  @override
  void dispose() {
    unawaited(_states.close());
    unawaited(_probes.close());
  }
}

void main() {
  late Directory tempDir;
  late Store store;
  late SyncStateStore stateStore;

  setUpAll(loadObjectBoxLibraryForTests);

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('sync-repo-');
    store = Store(getObjectBoxModel(), directory: tempDir.path);
    stateStore = SyncStateStore(
      store,
      environment: 'production',
      baseUrl: Uri.parse('https://api.example.org'),
    );
  });

  tearDown(() {
    store.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test(
    'orders featured first, tracks pending module count and deduplicates taps',
    () async {
      final tasks = _FakeSyncModule(id: 'tasks', initialPending: true);
      final requests = _FakeSyncModule(id: 'requests', initialPending: true);
      final primary = _FakeSyncModule(
        id: 'app_config',
        featured: true,
        iconSlug: 'settings',
      );
      addTearDown(tasks.close);
      addTearDown(requests.close);
      addTearDown(primary.close);

      final gate = Completer<void>();
      tasks.onSync = () async {
        await gate.future;
        tasks.setPending(false);
      };

      var clock = DateTime.utc(2026, 12, 30, 12, 40);
      final repo = DefaultSyncRepository(
        modules: [tasks, primary, requests],
        currentSession: _generation,
        stateStore: stateStore,
        now: () => clock,
      );
      addTearDown(repo.dispose);
      await pumpEventQueue();

      expect(repo.currentSnapshots.map((s) => s.id).toList(), [
        'app_config',
        'tasks',
        'requests',
      ]);
      expect(repo.pendingModulesCount, 2);

      // Duplicate concurrent tap joins single-flight run.
      final first = repo.syncModule('tasks');
      final second = repo.syncModule('tasks');
      await pumpEventQueue();
      expect(tasks.syncCalls, 1);
      expect(
        repo.currentSnapshots.firstWhere((s) => s.id == 'tasks').status,
        SyncItemStatus.syncing,
      );

      gate.complete();
      final results = await Future.wait([first, second]);
      expect(results.every((r) => r.succeeded), isTrue);
      expect(repo.pendingModulesCount, 1);
      expect(stateStore.loadLastSyncedAt('user-1', 'tasks'), clock);
    },
  );

  test('syncAll runs featured first, isolates non-primary errors and aborts on primary offline', () async {
    final order = <String>[];
    final primary = _FakeSyncModule(
      id: 'app_config',
      featured: true,
      iconSlug: 'settings',
    )..onSync = () async => order.add('app_config');
    final tasks = _FakeSyncModule(id: 'tasks', initialPending: true)
      ..onSync = () async {
        order.add('tasks');
        throw const SyncServerFailure();
      };
    final calendar = _FakeSyncModule(id: 'calendar', initialPending: true)
      ..onSync = () async {
        order.add('calendar');
        throw const SyncServerFailure();
      };
    addTearDown(primary.close);
    addTearDown(tasks.close);
    addTearDown(calendar.close);

    final repo = DefaultSyncRepository(
      modules: [tasks, calendar, primary],
      currentSession: _generation,
      stateStore: stateStore,
    );
    addTearDown(repo.dispose);
    await pumpEventQueue();

    final batch = await repo.syncAll();
    expect(order, ['app_config', 'tasks', 'calendar']);
    expect(batch.abortedByPrimary, isFalse);
    expect(batch.hasFailures, isTrue);
    expect(
      repo.currentSnapshots.firstWhere((s) => s.id == 'tasks').status,
      SyncItemStatus.error,
    );

    // Primary offline aborts remaining modules.
    order.clear();
    primary.onSync = () async {
      order.add('app_config');
      throw const SyncOfflineFailure();
    };
    final aborted = await repo.syncAll();
    expect(order, ['app_config']);
    expect(aborted.abortedByPrimary, isTrue);
  });

  test('auto-syncs pending modules on recovery while respecting foreground and biometric lock', () async {
    final reachability = _FakeReachability()..reportUnreachable();
    addTearDown(reachability.dispose);
    final tasks = _FakeSyncModule(id: 'tasks', initialPending: true);
    addTearDown(tasks.close);

    final repo = DefaultSyncRepository(
      modules: [tasks],
      currentSession: _generation,
      reachability: reachability,
      stateStore: stateStore,
    );
    addTearDown(repo.dispose);
    await pumpEventQueue();

    // Locked: recovery must NOT trigger sync until unlocked.
    repo.setBiometricLocked(true);
    reachability.emitState(ReachabilityState.online);
    await pumpEventQueue();
    expect(tasks.syncCalls, 0);

    // Unlocking while foreground + online triggers auto-sync.
    repo.setBiometricLocked(false);
    await pumpEventQueue();
    expect(tasks.syncCalls, 1);
    expect(repo.pendingModulesCount, 0);

    // Background pauses auto-sync until returning to foreground.
    tasks.setPending(true);
    repo.setForeground(false);
    reachability.emitProbeSuccess(wasOffline: true);
    await pumpEventQueue();
    expect(tasks.syncCalls, 1);

    repo.setForeground(true);
    await pumpEventQueue();
    expect(tasks.syncCalls, 2);
  });

  test('beforeRequest avoids re-entrancy deadlock via Zone and applies hybrid error policy', () async {
    final server = await LoopbackServer.start();
    addTearDown(server.stop);
    final tasks = _FakeSyncModule(id: 'tasks', initialPending: true);
    final docs = _FakeSyncModule(id: 'docs', initialPending: false);
    addTearDown(tasks.close);
    addTearDown(docs.close);

    var clock = DateTime.utc(2026, 12, 30, 12, 0);
    late DefaultSyncRepository repo;
    final transport = DioHttpTransport(
      baseUrl: Uri.parse(server.origin),
      onBeforeRequest: (request) => repo.beforeRequest(request),
    );
    addTearDown(transport.dispose);

    repo = DefaultSyncRepository(
      modules: [tasks, docs],
      currentSession: _generation,
      stateStore: stateStore,
      errorCooldown: const Duration(seconds: 30),
      now: () => clock,
    );
    addTearDown(repo.dispose);
    await pumpEventQueue();

    // Re-entrancy inside module.sync() sends HTTP through the same transport
    // without deadlocking even without bypassPendingSync!
    tasks.onSync = () async {
      await transport.send(
        HttpRequest(method: HttpMethod.post, path: '/tasks/sync', body: '{}'),
      );
      throw const SyncConflictFailure();
    };

    // Request belonging to the failing module is blocked.
    await expectLater(
      transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/tasks',
          syncModuleId: 'tasks',
        ),
      ),
      throwsA(
        isA<net.HttpFailure>().having((e) => e.statusCode, 'status', 409),
      ),
    );
    expect(tasks.syncCalls, 1);

    // Unrelated module request proceeds immediately (no poison pill), and
    // cooldown prevents spamming tasks.sync().
    final docsReply = await transport.send(
      HttpRequest(method: HttpMethod.get, path: '/docs', syncModuleId: 'docs'),
    );
    expect(docsReply.statusCode, 200);
    expect(tasks.syncCalls, 1);

    // Request for tasks while in cooldown stays blocked without retrying.
    await expectLater(
      transport.send(
        HttpRequest(
          method: HttpMethod.get,
          path: '/tasks',
          syncModuleId: 'tasks',
        ),
      ),
      throwsA(
        isA<net.HttpFailure>().having((e) => e.statusCode, 'status', 409),
      ),
    );
    expect(tasks.syncCalls, 1);

    // Explicit feature open ignores cooldown and attempts sync immediately.
    tasks.onSync = () async => tasks.setPending(false);
    await repo.syncModuleIfPending('tasks', ignoreCooldown: true);
    expect(tasks.syncCalls, 2);
    expect(repo.pendingModulesCount, 0);
  });

  test('clearSession discards in-flight completions and deletes persisted timestamps', () async {
    final gate = Completer<void>();
    final primary = _FakeSyncModule(
      id: 'app_config',
      featured: true,
      iconSlug: 'settings',
    )..onSync = () => gate.future;
    addTearDown(primary.close);

    final repo = DefaultSyncRepository(
      modules: [primary],
      currentSession: _generation,
      stateStore: stateStore,
    );
    addTearDown(repo.dispose);
    stateStore.saveLastSyncedAt(
      'user-1',
      'app_config',
      DateTime.utc(2026, 12, 30, 12),
    );

    final inFlight = repo.syncModule('app_config');
    await pumpEventQueue();
    repo.clearSession();
    gate.complete();

    final result = await inFlight;
    expect(result.failure, isA<SyncCancelledFailure>());
    expect(stateStore.loadAllForUser('user-1'), isEmpty);
  });

  test(
    'offline failure does not leave stale error badge on reconnect',
    () async {
      final reachability = _FakeReachability();
      addTearDown(reachability.dispose);
      final primary = _FakeSyncModule(
        id: 'app_config',
        featured: true,
        iconSlug: 'settings',
      )..onSync = () async => throw const SyncOfflineFailure();
      addTearDown(primary.close);

      final repo = DefaultSyncRepository(
        modules: [primary],
        currentSession: _generation,
        reachability: reachability,
        stateStore: stateStore,
      );
      addTearDown(repo.dispose);
      await pumpEventQueue();

      final failed = await repo.syncModule('app_config');
      expect(failed.failure, isA<SyncOfflineFailure>());
      expect(repo.isOffline, isTrue);

      reachability.emitState(ReachabilityState.online);
      await pumpEventQueue();
      expect(
        repo.currentSnapshots.firstWhere((s) => s.id == 'app_config').status,
        SyncItemStatus.synced,
      );
    },
  );

  test('late completion from prior session does not clear active in-flight module of next session', () async {
    final firstGate = Completer<void>();
    final secondGate = Completer<void>();
    var calls = 0;
    final tasks = _FakeSyncModule(id: 'tasks', initialPending: true)
      ..onSync = () {
        calls++;
        return calls == 1 ? firstGate.future : secondGate.future;
      };
    addTearDown(tasks.close);

    var currentUser = 'user-a';
    final repo = DefaultSyncRepository(
      modules: [tasks],
      currentSession: () => _generation(currentUser),
      stateStore: stateStore,
    );
    addTearDown(repo.dispose);
    await pumpEventQueue();

    final runA = repo.syncModule('tasks');
    await pumpEventQueue();
    repo.clearSession();
    currentUser = 'user-b';

    final runB = repo.syncModule('tasks');
    await pumpEventQueue();
    firstGate.complete();
    await runA;

    // Account B's run must remain registered and syncing.
    expect(
      repo.currentSnapshots.firstWhere((s) => s.id == 'tasks').status,
      SyncItemStatus.syncing,
    );
    final duplicateB = repo.syncModule('tasks');
    expect(calls, 2);

    secondGate.complete();
    final outcomes = await Future.wait([runB, duplicateB]);
    expect(outcomes.every((r) => r.succeeded), isTrue);
  });

  test('syncPending runs follow-up pass for newly pending module and aborts on 429', () async {
    final tasksGate = Completer<void>();
    final tasks = _FakeSyncModule(id: 'tasks', initialPending: true);
    tasks.onSync = () async {
      await tasksGate.future;
      tasks.setPending(false);
    };
    final docs = _FakeSyncModule(id: 'docs', initialPending: false);
    addTearDown(tasks.close);
    addTearDown(docs.close);

    final repo = DefaultSyncRepository(
      modules: [tasks, docs],
      currentSession: _generation,
      stateStore: stateStore,
    );
    addTearDown(repo.dispose);
    await pumpEventQueue();

    final firstBatch = repo.syncPending();
    await pumpEventQueue();

    // While tasks is in flight, docs becomes pending and triggers beforeRequest.
    docs.setPending(true);
    await pumpEventQueue();
    final beforeDocs = repo.beforeRequest(
      HttpRequest(method: HttpMethod.get, path: '/docs', syncModuleId: 'docs'),
    );
    tasksGate.complete();
    await Future.wait([firstBatch, beforeDocs]);
    expect(tasks.syncCalls, 1);
    expect(docs.syncCalls, 1);
    expect(repo.pendingModulesCount, 0);

    // 429 aborts remaining pending modules in syncPending.
    tasks.setPending(true);
    docs.setPending(true);
    await pumpEventQueue();
    tasks.onSync = () async =>
        throw const SyncRateLimitedFailure(retryAfter: Duration(seconds: 10));
    final rateLimited = await repo.syncPending(ignoreCooldown: true);
    expect(rateLimited.abortedByPrimary, isTrue);
    expect(docs.syncCalls, 1);
  });

  test(
    'offline fast return does not leave a stale task after recovery',
    () async {
      final reachability = _FakeReachability()..reportUnreachable();
      final module = _FakeSyncModule(id: 'tasks', initialPending: true);
      final repo = DefaultSyncRepository(
        modules: [module],
        currentSession: _generation,
        reachability: reachability,
      );
      addTearDown(reachability.dispose);
      addTearDown(module.close);
      addTearDown(repo.dispose);

      expect(
        (await repo.syncModule(module.id)).failure,
        isA<SyncOfflineFailure>(),
      );
      expect(repo.currentSnapshots.single.status, SyncItemStatus.pending);

      reachability.emitState(ReachabilityState.online);
      expect((await repo.syncModule(module.id)).succeeded, isTrue);
      expect(module.syncCalls, 1);
    },
  );

  test(
    'synchronous module failures stay typed and release the execution',
    () async {
      final module = _FakeSyncModule(id: 'tasks', initialPending: true)
        ..onSync = () => throw const SyncConflictFailure();
      final repo = DefaultSyncRepository(
        modules: [module],
        currentSession: _generation,
      );
      addTearDown(module.close);
      addTearDown(repo.dispose);

      expect(
        (await repo.syncModule(module.id)).failure,
        isA<SyncConflictFailure>(),
      );
      module.onSync = null;
      expect((await repo.syncModule(module.id)).succeeded, isTrue);
      expect(module.syncCalls, 2);
    },
  );

  for (final lock in [false, true]) {
    test(
      'auto-sync stops before the next module on ${lock ? 'lock' : 'pause'}',
      () async {
        final done = Completer<void>();
        final first = _FakeSyncModule(id: 'first', initialPending: true)
          ..onSync = () => done.future;
        final second = _FakeSyncModule(id: 'second', initialPending: true);
        final repo = DefaultSyncRepository(
          modules: [first, second],
          currentSession: _generation,
        );
        addTearDown(first.close);
        addTearDown(second.close);
        addTearDown(repo.dispose);

        repo.setForeground(true);
        expect(first.syncCalls, 1);
        if (lock) {
          repo.setBiometricLocked(true);
        } else {
          repo.setForeground(false);
        }
        done.complete();
        await pumpEventQueue();
        expect(second.syncCalls, 0);
        expect(repo.currentSnapshots.last.status, SyncItemStatus.pending);
      },
    );
  }

  test('uses a fresh reachability probe before syncing on resume', () async {
    var probes = 0;
    final monitor = HttpServerReachability(
      probe: () async => ++probes == 1,
      idleCheckInterval: null,
    );
    final module = _FakeSyncModule(id: 'tasks', initialPending: true);
    final repo = DefaultSyncRepository(
      modules: [module],
      currentSession: _generation,
      reachability: monitor,
    );
    addTearDown(monitor.dispose);
    addTearDown(module.close);
    addTearDown(repo.dispose);

    final firstProbe = monitor.check(force: true);
    expect(await firstProbe, isTrue);
    repo.setForeground(false);
    await pumpEventQueue();
    final callsBeforeResuming = module.syncCalls;
    module.setPending(true);
    repo.setForeground(true);
    await pumpEventQueue();
    expect(probes, 2);
    expect(module.syncCalls, callsBeforeResuming);
    expect(repo.isOffline, isTrue);
  });

  test('honors Retry-After beyond cooldown on explicit feature open and manual sync', () async {
    var elapsed = Duration.zero;
    final module = _FakeSyncModule(id: 'tasks', initialPending: true)
      ..onSync = () =>
          throw const SyncRateLimitedFailure(retryAfter: Duration(minutes: 2));
    final repo = DefaultSyncRepository(
      modules: [module],
      currentSession: _generation,
      elapsed: () => elapsed,
    );
    addTearDown(module.close);
    addTearDown(repo.dispose);

    await repo.syncPending();
    elapsed = const Duration(seconds: 31);
    await repo.syncModuleIfPending(module.id);
    await repo.syncPending(ignoreCooldown: true);
    final result = await repo.syncModule(module.id);
    expect(
      result.failure,
      const SyncRateLimitedFailure(retryAfter: Duration(seconds: 89)),
    );
    expect(module.syncCalls, 1);

    elapsed = const Duration(minutes: 2);
    module.onSync = null;
    await repo.syncModuleIfPending(module.id);
    expect(module.syncCalls, 2);
    expect(repo.pendingModulesCount, 0);
  });

  test(
    'a changed session detaches its queue and stops late transport sends',
    () async {
      final server = await LoopbackServer.start();
      final transport = DioHttpTransport(baseUrl: Uri.parse(server.origin));
      final go = Completer<void>();
      final changes = StreamController<void>.broadcast();
      SessionGeneration? current = _generation('same-user', 'old-session');
      final module = _FakeSyncModule(id: 'tasks');
      module.pendingFor = (session) => session.sessionId == 'old-session';
      module.runScoped = (_) async {
        await go.future;
        await transport.send(
          HttpRequest(
            method: HttpMethod.get,
            path: '/status',
            bypassPendingSync: true,
          ),
        );
      };
      final repo = DefaultSyncRepository(
        modules: [module],
        currentSession: () => current,
        sessionChanges: changes.stream,
      );
      addTearDown(server.stop);
      addTearDown(transport.dispose);
      addTearDown(changes.close);
      addTearDown(module.close);
      addTearDown(repo.dispose);

      expect(repo.pendingModulesCount, 1);
      final old = repo.syncModule(module.id);
      current = null;
      repo.clearSession();
      expect(repo.pendingModulesCount, 0);
      current = _generation('same-user', 'new-session');
      changes.add(null);
      await pumpEventQueue();
      go.complete();

      expect((await old).failure, isA<SyncCancelledFailure>());
      expect(repo.pendingModulesCount, 0);
      expect(repo.currentSnapshots.single.lastSyncedAt, isNull);
      expect(server.requests, isEmpty);
    },
  );

  test('rejects duplicate module IDs at registration', () {
    final first = _FakeSyncModule(id: 'tasks');
    final second = _FakeSyncModule(id: 'tasks');
    addTearDown(first.close);
    addTearDown(second.close);
    expect(
      () => DefaultSyncRepository(
        modules: [first, second],
        currentSession: _generation,
      ),
      throwsArgumentError,
    );
  });
}
