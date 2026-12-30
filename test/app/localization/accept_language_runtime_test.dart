import 'dart:async';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_avatar_services.dart';
import '../../helpers/fake_biometric_services.dart';

class _ControlledMenuRepository implements MenuRepository {
  _ControlledMenuRepository({required this.appLanguage});

  final AppLanguage appLanguage;
  int loadCalls = 0;
  int clearCalls = 0;
  int cancelled = 0;

  @override
  void cancelPending() => cancelled++;
  final List<String> requestedLanguages = [];
  Future<MenuCatalog> Function(String language)? loader;

  final _byLanguage = <String, MenuCatalog>{};

  @override
  MenuCatalog? readCachedMenu() => _byLanguage[appLanguage.tag];

  @override
  Stream<MenuCatalog?> watchMenu() => const Stream.empty();

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    final tag = appLanguage.tag;
    final version = cancelled;
    final value = await _load();
    if (version == cancelled) _byLanguage[tag] = value;
    return value;
  }

  Future<MenuCatalog> _load() {
    loadCalls++;
    final lang = appLanguage.tag;
    requestedLanguages.add(lang);
    final custom = loader;
    if (custom != null) return custom(lang);
    return Future.value(
      MenuCatalog(
        generatedAt: DateTime.utc(2026, 12, 29),
        groups: [
          MenuGroup(
            id: 'daily',
            title: lang == 'pt-BR' ? 'Dia a dia' : 'Daily',
            order: 1,
            items: [
              MenuItem(
                featureId: 'tasks',
                icon: 'tasks',
                title: lang == 'pt-BR' ? 'Tarefas' : 'Tasks',
                description: lang == 'pt-BR' ? 'Rotina diária' : 'Daily work',
                order: 1,
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void clearCache() {
    _byLanguage.clear();
    clearCalls++;
  }
}

class _ControlledHomeRepository implements HomeRepository {
  _ControlledHomeRepository({required this.appLanguage});

  final AppLanguage appLanguage;
  int loadCalls = 0;
  int clearCalls = 0;
  int cancelled = 0;

  @override
  void cancelPending() => cancelled++;
  final List<String> requestedLanguages = [];
  Future<HomeFeed> Function(String language)? loader;

  final _byLanguage = <String, HomeFeed>{};

  @override
  HomeFeed? readCachedHome() => _byLanguage[appLanguage.tag];

  @override
  Stream<HomeFeed?> watchHome() => const Stream.empty();

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async {
    final tag = appLanguage.tag;
    final version = cancelled;
    final value = await _load();
    if (version == cancelled) _byLanguage[tag] = value;
    return value;
  }

  Future<HomeFeed> _load() {
    loadCalls++;
    final lang = appLanguage.tag;
    requestedLanguages.add(lang);
    final custom = loader;
    if (custom != null) return custom(lang);
    return Future.value(
      HomeFeed(
        generatedAt: DateTime.utc(2026, 12, 29),
        widgets: [
          HomeWidget(
            featureId: 'tasks',
            icon: 'tasks',
            title: lang == 'pt-BR' ? 'Resumo tarefas' : 'Tasks summary',
            order: 1,
            status: HomeWidgetStatus.ok,
            schemaVersion: 1,
          ),
        ],
      ),
    );
  }

  @override
  Future<HomeWidget> loadWidget(String featureId) => throw UnimplementedError();

  @override
  void clearCache() {
    _byLanguage.clear();
    clearCalls++;
  }
}

void main() {
  testWidgets(
    'runtime locale change updates AppLanguage, reloads Menu and Home only when effective language changes while authenticated, and preserves tab, search query, theme and session',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(dispatcher.clearLocalesTestValue);

      final appLanguage = AppLanguage('en');
      final themeViewModel = ThemeViewModel();
      final menuRepo = _ControlledMenuRepository(appLanguage: appLanguage);
      final homeRepo = _ControlledHomeRepository(appLanguage: appLanguage);
      final auth = FakeAuthRepository();
      final session = SessionController(auth);
      addTearDown(session.dispose);
      await auth.login(email: 'alex@example.org', password: 'secret');

      await tester.pumpWidget(
        App(
          themeViewModel: themeViewModel,
          session: session,
          appLanguage: appLanguage,
          createAuthViewModel: () => AuthViewModel(auth),
          createProfileViewModel: createFakeProfileViewModel,
          createMenuViewModel: () => MenuViewModel(menuRepo),
          createHomeViewModel: (onInvalidated) =>
              HomeViewModel(homeRepo, onCatalogInvalidated: onInvalidated),
        ),
      );
      await tester.pumpAndSettle();
      themeViewModel.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      // Open Menu tab once so both Home and Menu view-models are active,
      // and enter a local search query that must survive locale changes.
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ta');
      await tester.pumpAndSettle();
      expect(appLanguage.tag, 'en');
      expect(homeRepo.loadCalls, 1);
      expect(menuRepo.loadCalls, 1);
      expect(find.text('Tasks'), findsOneWidget);

      // Switching en-US -> pt-BR updates tag, reloads both feeds, and keeps
      // active tab, search query, theme mode and session intact.
      dispatcher.localesTestValue = const [Locale('pt', 'BR')];
      await tester.pumpAndSettle();
      expect(appLanguage.tag, 'pt-BR');
      expect(homeRepo.loadCalls, 2);
      expect(menuRepo.loadCalls, 2);
      expect(homeRepo.clearCalls, 0);
      expect(homeRepo.cancelled, 1);
      expect(menuRepo.clearCalls, 0);
      expect(menuRepo.cancelled, 1);
      expect(homeRepo.requestedLanguages, ['en', 'pt-BR']);
      expect(menuRepo.requestedLanguages, ['en', 'pt-BR']);
      expect(find.text('Tarefas'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'ta',
      );
      expect(themeViewModel.themeMode, ThemeMode.dark);
      expect(session.isAuthenticated, isTrue);

      // Switching pt-BR -> pt-PT keeps effective tag pt-BR: no redundant reload.
      dispatcher.localesTestValue = const [Locale('pt', 'PT')];
      await tester.pumpAndSettle();
      expect(appLanguage.tag, 'pt-BR');
      expect(homeRepo.loadCalls, 2);
      expect(menuRepo.loadCalls, 2);

      // Signing out stops reloads on subsequent locale changes while still
      // updating the tag for the next request (e.g. login).
      await session.signOut();
      await tester.pumpAndSettle();
      final homeLoadsAfterLogout = homeRepo.loadCalls;
      final menuLoadsAfterLogout = menuRepo.loadCalls;

      dispatcher.localesTestValue = const [Locale('en', 'US')];
      await tester.pumpAndSettle();
      expect(appLanguage.tag, 'en');
      expect(homeRepo.loadCalls, homeLoadsAfterLogout);
      expect(menuRepo.loadCalls, menuLoadsAfterLogout);
    },
  );

  testWidgets(
    'background locale change invalidates locally and reloads exactly once on resume without network calls while paused',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(dispatcher.clearLocalesTestValue);

      final appLanguage = AppLanguage('en');
      final menuRepo = _ControlledMenuRepository(appLanguage: appLanguage);
      final homeRepo = _ControlledHomeRepository(appLanguage: appLanguage);
      final auth = FakeAuthRepository();
      final session = SessionController(auth);
      addTearDown(session.dispose);
      await auth.login(email: 'alex@example.org', password: 'secret');

      await tester.pumpWidget(
        App(
          themeViewModel: ThemeViewModel(),
          session: session,
          appLanguage: appLanguage,
          createAuthViewModel: () => AuthViewModel(auth),
          createProfileViewModel: createFakeProfileViewModel,
          createMenuViewModel: () => MenuViewModel(menuRepo),
          createHomeViewModel: (onInvalidated) =>
              HomeViewModel(homeRepo, onCatalogInvalidated: onInvalidated),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(homeRepo.loadCalls, 1);
      expect(menuRepo.loadCalls, 1);

      // Background the app following Flutter's lifecycle transition sequence,
      // change locale in OS settings, verify 0 network loads while paused and
      // local cache invalidation occurred.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      dispatcher.localesTestValue = const [Locale('pt', 'BR')];
      await tester.pump();
      expect(appLanguage.tag, 'pt-BR');
      expect(homeRepo.loadCalls, 1);
      expect(menuRepo.loadCalls, 1);
      expect(homeRepo.clearCalls, 0);
      expect(homeRepo.cancelled, 1);
      expect(menuRepo.clearCalls, 0);
      expect(menuRepo.cancelled, 1);

      // Returning to foreground reloads each catalog exactly once.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(homeRepo.loadCalls, 2);
      expect(menuRepo.loadCalls, 2);
      expect(homeRepo.requestedLanguages, ['en', 'pt-BR']);
      expect(menuRepo.requestedLanguages, ['en', 'pt-BR']);
      expect(find.text('Tarefas'), findsOneWidget);
      await session.signOut();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'locale change during session renewal discards in-flight cancellations without error and reloads once renewed',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(dispatcher.clearLocalesTestValue);

      var now = DateTime.utc(2026, 12, 29, 12, 0);
      final appLanguage = AppLanguage('en');
      final menuRepo = _ControlledMenuRepository(appLanguage: appLanguage);
      final homeRepo = _ControlledHomeRepository(appLanguage: appLanguage);
      final auth = FakeAuthRepository();
      final session = SessionController(auth, now: () => now);
      addTearDown(session.dispose);

      AuthSession buildSession({required Duration accessLifetime}) =>
          AuthSession(
            user: AuthUser(
              id: 'user-fixture',
              name: 'Test User',
              email: 'alex@example.org',
              roles: const ['USER'],
            ),
            issuedAt: now,
            expiresAt: now.add(accessLifetime),
            refreshExpiresAt: now.add(const Duration(days: 7)),
            sessionExpiresAt: now.add(const Duration(days: 30)),
          );

      auth.emit(buildSession(accessLifetime: const Duration(minutes: 15)));

      await tester.pumpWidget(
        App(
          themeViewModel: ThemeViewModel(),
          session: session,
          appLanguage: appLanguage,
          createAuthViewModel: () => AuthViewModel(auth),
          createProfileViewModel: createFakeProfileViewModel,
          createMenuViewModel: () => MenuViewModel(menuRepo),
          createHomeViewModel: (onInvalidated) =>
              HomeViewModel(homeRepo, onCatalogInvalidated: onInvalidated),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(homeRepo.loadCalls, 1);
      expect(menuRepo.loadCalls, 1);

      // Simulate in-flight refresh requests started before the locale change.
      final staleHome = Completer<HomeFeed>();
      final staleMenu = Completer<MenuCatalog>();
      homeRepo.loader = (_) => staleHome.future;
      menuRepo.loader = (_) => staleMenu.future;
      final homeView = tester.widget<HomeView>(
        find.byType(HomeView, skipOffstage: false),
      );
      final menuView = tester.widget<MenuView>(find.byType(MenuView));
      unawaited(homeView.onRefresh!());
      unawaited(menuView.onRefresh());
      await tester.pump();

      // Enter renewal state while the old-language requests are in flight.
      auth.renewGate = Completer<void>();
      now = now.add(const Duration(minutes: 16));
      session.revalidate();
      await tester.pump();
      expect(session.isRenewing, isTrue);

      // Change locale during renewal: no HTTP reload yet, stale requests are
      // invalidated without surfacing CancelledFailure.
      dispatcher.localesTestValue = const [Locale('pt', 'BR')];
      await tester.pump();
      expect(appLanguage.tag, 'pt-BR');
      expect(homeRepo.loadCalls, 2);
      expect(menuRepo.loadCalls, 2);
      expect(homeRepo.clearCalls, 0);
      expect(homeRepo.cancelled, 1);
      expect(menuRepo.clearCalls, 0);
      expect(menuRepo.cancelled, 1);

      // Complete the stale in-flight requests with cancellation failures,
      // mirroring QuarkusMenuRepository / QuarkusHomeRepository.
      homeRepo.loader = null;
      menuRepo.loader = null;
      staleHome.completeError(const HomeCancelledFailure());
      staleMenu.completeError(const MenuCancelledFailure());
      await tester.pump();
      expect(find.text('ERR_LOAD_MENU'), findsNothing);
      expect(find.text('ERR_LOAD_HOME'), findsNothing);
      expect(find.textContaining('cancelada'), findsNothing);
      expect(find.textContaining('cancelled'), findsNothing);

      // Finish renewal: Home and Menu reload exactly once in pt-BR.
      auth.renewalSession = buildSession(
        accessLifetime: const Duration(minutes: 15),
      );
      auth.renewGate!.complete();
      await tester.pumpAndSettle();
      expect(menuRepo.requestedLanguages, ['en', 'en', 'pt-BR']);
      expect(homeRepo.requestedLanguages, ['en', 'en', 'pt-BR']);
      expect(find.text('Tarefas'), findsOneWidget);
      expect(find.text('ERR_LOAD_MENU'), findsNothing);
      await session.signOut();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'locale change while biometric gate is locked updates AppLanguage without network calls',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(dispatcher.clearLocalesTestValue);

      final appLanguage = AppLanguage('en');
      final menuRepo = _ControlledMenuRepository(appLanguage: appLanguage);
      final homeRepo = _ControlledHomeRepository(appLanguage: appLanguage);
      final auth = FakeAuthRepository();
      final session = SessionController(auth);
      addTearDown(session.dispose);
      final prefs = FakeBiometricUnlockPreferences()
        ..values['user-fixture'] = true;
      final biometricAuth = FakeBiometricAuthRepository()
        ..outcome = BiometricAuthOutcome.cancelled;
      final gate = BiometricGateController(
        prefs,
        biometricAuth,
        () async => session.signOut(),
      );
      addTearDown(gate.dispose);
      gate.start(sessionRestored: true, userId: 'user-fixture');
      await auth.login(email: 'alex@example.org', password: 'secret');

      await tester.pumpWidget(
        App(
          themeViewModel: ThemeViewModel(),
          session: session,
          appLanguage: appLanguage,
          biometricGate: gate,
          createAuthViewModel: () => AuthViewModel(auth),
          createProfileViewModel: createFakeProfileViewModel,
          createMenuViewModel: () => MenuViewModel(menuRepo),
          createHomeViewModel: (onInvalidated) =>
              HomeViewModel(homeRepo, onCatalogInvalidated: onInvalidated),
        ),
      );
      await tester.pumpAndSettle();
      expect(gate.isLocked, isTrue);

      dispatcher.localesTestValue = const [Locale('pt', 'BR')];
      await tester.pump();
      expect(appLanguage.tag, 'pt-BR');
      expect(homeRepo.loadCalls, 0);
      expect(menuRepo.loadCalls, 0);
      await session.signOut();
      await tester.pumpAndSettle();
    },
  );
}
