import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHomeRepository implements HomeRepository {
  HomeFeed? cachedFeed;
  HomeFeed? nextFeed;
  HomeFailure? nextFeedFailure;
  Completer<void>? loadGate;
  HomeWidget? nextWidget;
  HomeFailure? nextWidgetFailure;
  int loadCalls = 0;
  int cleared = 0;

  @override
  HomeFeed? readCachedHome() => cachedFeed;

  @override
  Stream<HomeFeed?> watchHome() => const Stream.empty();

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async {
    loadCalls++;
    final gate = loadGate;
    if (gate != null) {
      await gate.future;
    }
    final failure = nextFeedFailure;
    if (failure != null) throw failure;
    return cachedFeed = nextFeed!;
  }

  @override
  Future<HomeWidget> loadWidget(String featureId) async {
    final failure = nextWidgetFailure;
    if (failure != null) {
      if (failure is HomeFeatureAccessDeniedFailure ||
          failure is HomeFeatureDisabledFailure ||
          failure is HomeNotFoundFailure) {
        cachedFeed = cachedFeed?.removeWidget(featureId);
        clearCache();
      }
      throw failure;
    }
    cachedFeed = cachedFeed?.replaceWidget(nextWidget!);
    return nextWidget!;
  }

  @override
  void cancelPending() {}

  @override
  void clearCache() {
    cleared++;
  }
}

HomeFeed _sampleFeed() => HomeFeed(
  generatedAt: DateTime.utc(2026, 12, 27, 21),
  widgets: const [
    HomeWidget(
      featureId: 'tasks',
      title: 'Scheduled tasks',
      icon: 'tasks',
      actionLabel: 'View all',
      order: 1,
      status: HomeWidgetStatus.ok,
      schemaVersion: 1,
      badgeCount: 3,
      badgeTone: FeatureBadgeTone.primary,
      summary: {'nextTitle': 'Review release'},
    ),
    HomeWidget(
      featureId: 'reports',
      title: 'Reports',
      icon: 'chart',
      actionLabel: 'Details',
      order: 2,
      minAppVersion: AppVersion(2, 0, 0),
      status: HomeWidgetStatus.unavailable,
      schemaVersion: 1,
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
    'HomePage renders custom renderer, fallback, isolated retry and silent 403 removal',
    (tester) async {
      final repo = _FakeHomeRepository()..nextFeed = _sampleFeed();
      var invalidated = 0;
      final vm = HomeViewModel(repo, onCatalogInvalidated: () => invalidated++);
      var profileOpens = 0;
      final registry = HomeWidgetRendererRegistry({
        HomeWidgetRendererRegistry.keyFor('tasks', 1): (_, widget) =>
            Text('Custom: ${widget.summary!['nextTitle']}'),
      });

      await tester.pumpWidget(
        _app(
          HomePage(
            userName: 'Alex',
            viewModel: vm,
            rendererRegistry: registry,
            installedVersion: const AppVersion(1, 1, 0),
            onOpenProfile: () => profileOpens++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hello, Alex'), findsOneWidget);
      expect(find.text('SUMMARY'), findsOneWidget);
      expect(find.text('Custom: Review release'), findsOneWidget);
      expect(find.text('Could not refresh this summary.'), findsOneWidget);

      final avatar = find.bySemanticsLabel('Open Profile');
      expect(
        tester
            .getSemantics(avatar)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      await tester.tap(avatar);
      expect(profileOpens, 1);

      // Isolated retry returning 403 removes widget silently and invalidates Menu.
      repo.nextWidgetFailure = const HomeFeatureAccessDeniedFailure();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Reports'), findsNothing);
      expect(find.byType(DsDialog), findsNothing);
      expect(invalidated, 1);
      expect(repo.cleared, 1);
      expect(find.text('Scheduled tasks'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeView renders empty state, loading skeleton and update dialog',
    (tester) async {
      var explored = 0;
      await tester.pumpWidget(
        _app(
          HomeView(
            userName: 'Alex',
            feed: HomeFeed(
              generatedAt: DateTime.utc(2026, 12, 27),
              widgets: const [],
            ),
            onExploreMenu: () => explored++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No active summaries yet'), findsOneWidget);
      await tester.tap(find.text('Explore Menu'));
      expect(explored, 1);

      await tester.pumpWidget(
        _app(
          const HomeView(userName: 'Alex', isLoading: true),
          mode: ThemeMode.dark,
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel('Loading home…'), findsOneWidget);
      expect(find.byType(DsFeatureWidgetCard), findsNWidgets(3));

      // Action on widget requiring newer app version opens update dialog.
      await tester.pumpWidget(
        _app(
          HomeView(
            userName: 'Alex',
            installedVersion: const AppVersion(1, 0, 0),
            feed: HomeFeed(
              generatedAt: DateTime.utc(2026, 12, 27),
              widgets: const [
                HomeWidget(
                  featureId: 'future',
                  title: 'Future',
                  icon: 'unknown',
                  actionLabel: 'Open',
                  order: 1,
                  minAppVersion: AppVersion(3, 0, 0),
                  status: HomeWidgetStatus.ok,
                  schemaVersion: 99,
                  summary: {'x': 1},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No preview is available for this summary.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Update required'), findsOneWidget);
    },
  );

  testWidgets('HomeView global error fits compact dark screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _app(
        const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 540),
            textScaler: TextScaler.linear(1.5),
          ),
          child: HomeView(
            userName: 'Alex',
            failure: HomeRateLimitedFailure(retryAfter: Duration(seconds: 12)),
          ),
        ),
        mode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('ERR_LOAD_HOME'), findsOneWidget);
    expect(
      find.text('Too many requests. Try again in 12 seconds.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'HomePage stays silent on initial offline load when cached and shows dismissible Doop alert on pull-to-refresh',
    (tester) async {
      final repo = _FakeHomeRepository()
        ..cachedFeed = _sampleFeed()
        ..nextFeedFailure = const HomeUnavailableFailure();
      final vm = HomeViewModel(repo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(_app(HomePage(userName: 'Alex', viewModel: vm)));
      await tester.pumpAndSettle();

      // Cached feed stays visible and automatic offline sync does NOT display
      // the red banner.
      expect(repo.loadCalls, 1);
      expect(find.text('Scheduled tasks'), findsOneWidget);
      expect(find.byType(DsAlert), findsNothing);
      expect(find.text('Service unavailable'), findsNothing);

      // Manual pull-to-refresh shows the unified Doop error alert with title,
      // underlined Try again inside the alert, and an X dismiss button.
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

      // Tapping Try again inside the alert triggers the RefreshIndicator
      // loading spinner while retrying manually.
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
      expect(find.byType(DsAlert), findsOneWidget);

      // Tapping X dismisses the alert cleanly.
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(DsAlert), findsNothing);
      expect(find.text('Scheduled tasks'), findsOneWidget);
    },
  );
}
