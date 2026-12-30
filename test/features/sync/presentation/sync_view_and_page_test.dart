import 'dart:async';

import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';
import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/features/sync/domain/repositories/sync_repository.dart';
import 'package:app_flutter/features/sync/presentation/viewmodels/sync_view_model.dart';
import 'package:app_flutter/features/sync/presentation/views/sync_page.dart';
import 'package:app_flutter/features/sync/presentation/views/sync_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSyncRepository implements SyncRepository {
  _FakeSyncRepository(this._snapshots) : offline = false;

  List<SyncModuleSnapshot> _snapshots;
  bool offline;
  bool batchSyncing = false;
  SyncModuleResult nextModuleResult = const SyncModuleResult.success(
    moduleId: 'app_config',
  );
  SyncBatchResult nextBatchResult = const SyncBatchResult(results: []);
  int syncModuleCalls = 0;
  int syncAllCalls = 0;
  Completer<SyncModuleResult>? moduleCompletion;
  final StreamController<List<SyncModuleSnapshot>> _modules =
      StreamController<List<SyncModuleSnapshot>>.broadcast();
  final StreamController<ReachabilityState> _reachability =
      StreamController<ReachabilityState>.broadcast();

  void update(List<SyncModuleSnapshot> next) {
    _snapshots = next;
    _modules.add(next);
  }

  @override
  List<SyncModuleSnapshot> get currentSnapshots => _snapshots;

  @override
  int get pendingModulesCount =>
      _snapshots.where((m) => m.hasPendingChanges).length;

  @override
  bool get isOffline => offline;

  @override
  bool get isBatchSyncing => batchSyncing;

  @override
  Stream<List<SyncModuleSnapshot>> watchModules() async* {
    yield _snapshots;
    yield* _modules.stream;
  }

  @override
  Stream<int> watchPendingModulesCount() => Stream.value(pendingModulesCount);

  @override
  Stream<ReachabilityState> watchReachability() async* {
    yield offline ? ReachabilityState.offline : ReachabilityState.online;
    yield* _reachability.stream;
  }

  @override
  Future<bool> checkReachability({bool force = false}) async => !offline;

  @override
  Future<SyncModuleResult> syncModule(String moduleId) async {
    syncModuleCalls++;
    final completion = moduleCompletion;
    if (completion != null) return completion.future;
    return nextModuleResult;
  }

  @override
  Future<SyncBatchResult> syncAll() async {
    syncAllCalls++;
    return nextBatchResult;
  }

  @override
  Future<SyncBatchResult> syncPending({bool ignoreCooldown = false}) async =>
      nextBatchResult;

  @override
  Future<void> syncModuleIfPending(
    String moduleId, {
    bool ignoreCooldown = true,
  }) async {}

  @override
  Future<void> beforeRequest(HttpRequest request) async {}

  @override
  bool recordModuleSynced(String moduleId, {DateTime? syncedAt}) => true;

  @override
  void setForeground(bool isForeground) {}

  @override
  void clearSession() {}

  @override
  void setBiometricLocked(bool isLocked) {}

  @override
  void dispose() {
    unawaited(_modules.close());
    unawaited(_reachability.close());
  }
}

Widget _ptApp(Widget home, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: mode,
  locale: const Locale('pt'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  final sampleModules = [
    SyncModuleSnapshot(
      id: 'app_config',
      featured: true,
      iconSlug: 'settings',
      hasPendingChanges: false,
      status: SyncItemStatus.synced,
      lastSyncedAt: DateTime(2026, 12, 30, 12, 40),
    ),
    SyncModuleSnapshot(
      id: 'tasks',
      featured: false,
      iconSlug: 'tasks',
      title: 'Tarefas agendadas',
      hasPendingChanges: true,
      status: SyncItemStatus.pending,
      lastSyncedAt: DateTime(2026, 12, 30, 11, 15),
    ),
  ];

  testWidgets(
    'renders online PT screen with featured badge, textual pending badge and exact timestamp',
    (tester) async {
      await tester.pumpWidget(
        _ptApp(
          SyncView(
            modules: sampleModules,
            isOffline: false,
            isBatchSyncing: false,
            onSyncModule: (_) {},
            onSyncAll: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sincronização'), findsOneWidget);
      expect(find.text('Itens de sincronização'), findsOneWidget);
      expect(
        find.text('Toque em um item para sincronizar manualmente.'),
        findsOneWidget,
      );
      expect(find.text('Configurações do app'), findsOneWidget);
      expect(find.text('Principal'), findsOneWidget);
      expect(find.text('Menu, perfil e preferências'), findsOneWidget);
      expect(find.text('Sincronizado: 30/12/2026 · 12:40'), findsOneWidget);
      expect(find.text('Pendente'), findsOneWidget);
      expect(find.text('1 pendente'), findsNothing);
      expect(find.text('Sincronizar tudo'), findsOneWidget);
    },
  );

  testWidgets(
    'renders offline warning banner in dark mode and disables actions',
    (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        _ptApp(
          SyncView(
            modules: sampleModules,
            isOffline: true,
            isBatchSyncing: false,
            onSyncModule: (_) => tapped++,
            onSyncAll: () => tapped++,
          ),
          mode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sem conexão com o servidor'), findsOneWidget);
      expect(
        find.text('Aguardando reconexão para sincronizar.'),
        findsOneWidget,
      );
      expect(find.text('Pendente'), findsOneWidget);
      expect(tester.widget<DsButton>(find.byType(DsButton)).onPressed, isNull);
      await tester.tap(find.text('Tarefas agendadas'));
      expect(tapped, 0);
    },
  );

  testWidgets('SyncPage shows error snackbar when featured item fails', (
    tester,
  ) async {
    final repo = _FakeSyncRepository(sampleModules)
      ..nextModuleResult = const SyncModuleResult.failure(
        moduleId: 'app_config',
        failure: SyncServerFailure(),
      );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      _ptApp(SyncPage(createViewModel: () => SyncViewModel(repo))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Configurações do app'));
    await tester.pumpAndSettle();
    expect(repo.syncModuleCalls, 1);
    expect(
      find.text('Falha ao sincronizar configurações do app.'),
      findsOneWidget,
    );
  });

  testWidgets('SyncView fits compact 320x540 viewport with 1.5x text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _ptApp(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 540),
            textScaler: TextScaler.linear(1.5),
          ),
          child: SyncView(
            modules: [
              const SyncModuleSnapshot(
                id: 'app_config',
                featured: true,
                iconSlug: 'settings',
                hasPendingChanges: false,
                status: SyncItemStatus.error,
              ),
              ...sampleModules.skip(1),
            ],
            isOffline: true,
            isBatchSyncing: false,
            onSyncModule: (_) {},
            onSyncAll: () {},
          ),
        ),
        mode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Offline rows must never show the interactive retry hint.
    expect(find.text('Toque para tentar novamente.'), findsNothing);
    expect(find.text('Ainda não sincronizado'), findsOneWidget);
  });

  testWidgets('SyncPage suppresses error snackbar on cancel or unauthorized', (
    tester,
  ) async {
    final repo = _FakeSyncRepository(sampleModules)
      ..nextModuleResult = const SyncModuleResult.failure(
        moduleId: 'app_config',
        failure: SyncCancelledFailure(),
      );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      _ptApp(SyncPage(createViewModel: () => SyncViewModel(repo))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Configurações do app'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  test('duplicate manual actions publish only one completion effect', () async {
    final repo = _FakeSyncRepository(sampleModules)
      ..moduleCompletion = Completer<SyncModuleResult>();
    final model = SyncViewModel(repo);
    addTearDown(repo.dispose);
    addTearDown(model.dispose);

    final first = model.syncModule('app_config');
    await model.syncModule('app_config');
    await model.syncAll();
    repo.moduleCompletion!.complete(
      const SyncModuleResult.success(moduleId: 'app_config'),
    );
    await first;
    expect(repo.syncModuleCalls, 1);
    expect(repo.syncAllCalls, 0);
    expect(model.feedbackId, 1);
  });

  testWidgets('shows the global loading action during an item sync', (
    tester,
  ) async {
    await tester.pumpWidget(
      _ptApp(
        SyncView(
          isOffline: false,
          isBatchSyncing: false,
          modules: const [
            SyncModuleSnapshot(
              id: 'app_config',
              featured: true,
              iconSlug: 'settings',
              hasPendingChanges: false,
              status: SyncItemStatus.syncing,
            ),
          ],
          onSyncModule: (_) {},
          onSyncAll: () => fail('Global sync must be disabled'),
        ),
      ),
    );
    await tester.pump();
    final all = tester.widget<DsButton>(find.byType(DsButton).last);
    expect(all.isLoading, isTrue);
    expect(all.onPressed, isNull);
  });

  testWidgets('fits the complete timestamp at 320dp and 1.5x with Inter', (
    tester,
  ) async {
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))).load();
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _ptApp(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.5)),
            child: SyncView(
              isOffline: false,
              isBatchSyncing: false,
              modules: sampleModules,
              onSyncModule: (_) {},
              onSyncAll: () {},
            ),
          ),
        ),
      ),
    );
    final text = tester.renderObject<RenderParagraph>(
      find.text('Sincronizado: 30/12/2026 · 12:40'),
    );
    final painter = TextPainter(
      text: text.text,
      textDirection: text.textDirection,
      textScaler: text.textScaler,
      maxLines: 1,
    )..layout();
    expect(text.size.width, closeTo(painter.width, 0.1));
    painter.dispose();
  });
}
