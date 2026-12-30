import 'dart:async';

import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMenuRepository implements MenuRepository {
  MenuCatalog? cachedCatalog;
  MenuCatalog? nextCatalog;
  MenuFailure? nextFailure;
  Completer<void>? loadGate;
  int loadCalls = 0;
  int cleared = 0;

  @override
  MenuCatalog? readCachedMenu() => cachedCatalog;

  @override
  Stream<MenuCatalog?> watchMenu() => const Stream.empty();

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    loadCalls++;
    final gate = loadGate;
    if (gate != null) {
      await gate.future;
    }
    final failure = nextFailure;
    if (failure != null) throw failure;
    return cachedCatalog = nextCatalog!;
  }

  @override
  void cancelPending() {}

  @override
  void clearCache() {
    cachedCatalog = null;
    cleared++;
  }
}

MenuCatalog _buildCatalog() => MenuCatalog(
  generatedAt: DateTime.utc(2026, 12, 27, 21),
  groups: const [
    MenuGroup(
      id: 'daily',
      title: 'Daily',
      order: 1,
      items: [
        MenuItem(
          featureId: 'tasks',
          title: 'Scheduled tasks',
          description: 'Reminders and daily routine',
          icon: 'tasks',
          order: 1,
          minAppVersion: AppVersion(1, 0, 0),
          badgeCount: 3,
          badgeTone: FeatureBadgeTone.primary,
        ),
        MenuItem(
          featureId: 'reports',
          title: 'Reports',
          description: 'Monthly metrics',
          icon: 'chart',
          order: 2,
          minAppVersion: AppVersion(2, 0, 0),
        ),
      ],
    ),
  ],
);

Widget _app(Widget child, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: mode,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets(
    'MenuPage filters locally, handles empty search and update dialog',
    (tester) async {
      final repo = _FakeMenuRepository()..nextCatalog = _buildCatalog();
      final vm = MenuViewModel(repo);
      var storeOpens = 0;

      await tester.pumpWidget(
        _app(
          MenuPage(
            viewModel: vm,
            installedVersion: const AppVersion(1, 1, 0),
            onOpenStore: () => storeOpens++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DAILY'), findsOneWidget);
      expect(find.text('Scheduled tasks'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);

      // Tapping item with minAppVersion > installed opens the update dialog.
      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      expect(find.text('Update required'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(DsDialog),
          matching: find.text('Update'),
        ),
      );
      await tester.pumpAndSettle();
      expect(storeOpens, 1);

      // Local search filters items and shows empty state when unmatched.
      await tester.enterText(find.byType(TextField), 'nonexistent');
      await tester.pumpAndSettle();
      expect(find.text('No feature found'), findsOneWidget);
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Scheduled tasks'), findsOneWidget);
    },
  );

  testWidgets(
    'MenuPage opens single-action dialog on 403 and invalidates cache',
    (tester) async {
      final repo = _FakeMenuRepository()..nextCatalog = _buildCatalog();
      final vm = MenuViewModel(repo);
      var invalidated = 0;

      await tester.pumpWidget(
        _app(
          MenuPage(
            viewModel: vm,
            installedVersion: const AppVersion(1, 1, 0),
            onCatalogInvalidated: () => invalidated++,
            onOpenFeature: (_) async {
              repo.nextFailure = const MenuRateLimitedFailure(
                retryAfter: Duration(seconds: 30),
              );
              throw const MenuFeatureAccessDeniedFailure();
            },
          ),
          mode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Scheduled tasks'));
      await tester.pumpAndSettle();

      expect(find.text('Access not allowed'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      expect(invalidated, 1);
      expect(repo.cleared, 1);
      expect(find.text('Scheduled tasks'), findsNothing);
      expect(find.textContaining('Try again in 30 seconds'), findsOneWidget);
    },
  );

  testWidgets(
    'MenuView loading skeleton and 429 error fit compact dark screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _app(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 540),
              textScaler: TextScaler.linear(1.5),
            ),
            child: MenuView(
              catalog: null,
              filteredGroups: const [],
              isLoading: true,
              failure: null,
              searchQuery: '',
              onSearchChanged: (_) {},
              onClearSearch: () {},
              onRetry: () {},
              onRefresh: () async {},
            ),
          ),
          mode: ThemeMode.dark,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Loading features…'), findsOneWidget);

      await tester.pumpWidget(
        _app(
          MenuView(
            catalog: null,
            filteredGroups: const [],
            isLoading: false,
            failure: const MenuRateLimitedFailure(
              retryAfter: Duration(seconds: 30),
            ),
            searchQuery: '',
            onSearchChanged: (_) {},
            onClearSearch: () {},
            onRetry: () {},
            onRefresh: () async {},
          ),
          mode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Too many requests. Try again in 30 seconds.'),
        findsOneWidget,
      );
      expect(find.text('ERR_LOAD_MENU'), findsOneWidget);
    },
  );

  testWidgets(
    'MenuPage stays silent on initial offline load when cached and shows dismissible Doop alert on pull-to-refresh',
    (tester) async {
      final repo = _FakeMenuRepository()
        ..cachedCatalog = _buildCatalog()
        ..nextFailure = const MenuUnavailableFailure();
      final vm = MenuViewModel(repo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(_app(MenuPage(viewModel: vm)));
      await tester.pumpAndSettle();

      // Cached catalog stays visible and automatic offline sync stays silent.
      expect(repo.loadCalls, 1);
      expect(find.text('Scheduled tasks'), findsOneWidget);
      expect(find.byType(DsAlert), findsNothing);

      // Pulling down manually triggers refresh and shows the unified Doop alert.
      await tester.drag(find.text('Scheduled tasks'), const Offset(0, 320));
      await tester.pumpAndSettle();

      expect(repo.loadCalls, 2);
      expect(find.byType(DsAlert), findsOneWidget);
      expect(find.text('Service unavailable'), findsOneWidget);
      expect(
        find.text(
          'The service is not responding right now. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      final retryInsideAlert = find.descendant(
        of: find.byType(DsAlert),
        matching: find.text('Try again'),
      );
      expect(retryInsideAlert, findsOneWidget);

      final retryGate = Completer<void>();
      repo.loadGate = retryGate;
      await tester.tap(retryInsideAlert);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);
      expect(repo.loadCalls, 3);

      repo.loadGate = null;
      retryGate.complete();
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(DsAlert), findsNothing);
      expect(find.text('Scheduled tasks'), findsOneWidget);
    },
  );
}
