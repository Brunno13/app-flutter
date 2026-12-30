import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/static_edit_profile_view.dart';
import '../../helpers/static_profile_view.dart';
import '../../helpers/static_security_view.dart';

void main() {
  Future<GoRouter> pumpAuthRouter(
    WidgetTester tester, {
    required bool Function() isAuthenticated,
    ChangeNotifier? sessionRefresh,
  }) async {
    final router = createAppRouter(
      homeBuilder: (_) => const HomeView(userName: 'Test User'),
      menuBuilder: (_) => const Text('Menu route'),
      profileBuilder: (_) => staticProfileView(),
      editProfileBuilder: (_) => staticEditProfileView(),
      securityBuilder: (_) => staticSecurityView(),
      syncBuilder: (_) => SyncView(
        modules: const [],
        isOffline: false,
        isBatchSyncing: false,
        onSyncModule: (_) {},
        onSyncAll: () {},
      ),
      loginBuilder: (_) => const Text('Sign in route'),
      sessionRefresh: sessionRefresh,
      isAuthenticated: isAuthenticated,
    );

    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();

    return router;
  }

  Future<GoRouter> pumpRouter(WidgetTester tester) =>
      pumpAuthRouter(tester, isAuthenticated: () => true);

  testWidgets('the public home route renders the home feature', (tester) async {
    await pumpRouter(tester);

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Hello, Test User'), findsOneWidget);
  });

  testWidgets('the home route keeps its public path and name', (tester) async {
    final router = await pumpRouter(tester);

    expect(HomeRoute.path, '/');
    expect(router.namedLocation(HomeRoute.name), HomeRoute.path);
  });

  testWidgets('the profile route keeps its public path and name', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    expect(ProfileRoute.path, '/profile');
    expect(router.namedLocation(ProfileRoute.name), ProfileRoute.path);
  });

  testWidgets('the edit profile route keeps its public path and name', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    expect(EditProfileRoute.path, '/profile/edit');
    expect(router.namedLocation(EditProfileRoute.name), EditProfileRoute.path);
  });

  testWidgets('the security route keeps its public path and name', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    expect(SecurityRoute.path, '/profile/security');
    expect(router.namedLocation(SecurityRoute.name), SecurityRoute.path);
  });

  testWidgets(
    'the sync route pushes without bottom navigation and stays private',
    (tester) async {
      var signedIn = true;
      final refresh = ChangeNotifier();
      addTearDown(refresh.dispose);

      final router = await pumpAuthRouter(
        tester,
        isAuthenticated: () => signedIn,
        sessionRefresh: refresh,
      );

      expect(SyncRoute.path, '/profile/sync');
      expect(router.namedLocation(SyncRoute.name), SyncRoute.path);

      router.push(SyncRoute.path);
      await tester.pumpAndSettle();

      expect(find.byType(SyncView), findsOneWidget);
      expect(find.byType(DsBottomNavigation), findsNothing);

      signedIn = false;
      refresh.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Sign in route'), findsOneWidget);
      expect(find.byType(SyncView), findsNothing);
    },
  );

  testWidgets('the edit profile deep link opens the edit screen', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go(EditProfileRoute.path);
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile Data'), findsOneWidget);
    expect(find.text('Personal Data'), findsOneWidget);
  });

  testWidgets('the security deep link opens the security screen', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go(SecurityRoute.path);
    await tester.pumpAndSettle();

    expect(find.text('Security & Sessions'), findsOneWidget);
    expect(find.text('Biometric Authentication'), findsOneWidget);
  });

  testWidgets('the demo route is retired', (tester) async {
    final router = await pumpRouter(tester);
    router.go('/notes');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
  });

  testWidgets('long deep links stay private and allow recovery', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    router.go('/private-path?code=${'x' * 4096}#private-fragment');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('private-path'), findsNothing);
    expect(find.textContaining('code='), findsNothing);
    expect(find.textContaining('private-fragment'), findsNothing);
    await tester.tap(find.text('Go home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('unknown locations fail explicitly and recover to home', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go('/not-a-public-route');
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsNothing);
    expect(find.text('Page not found'), findsOneWidget);

    await tester.tap(find.text('Go home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Hello, Test User'), findsOneWidget);
  });

  testWidgets('the sign-in route keeps its public path and name', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    expect(AuthRoute.path, '/login');
    expect(router.namedLocation(AuthRoute.name), AuthRoute.path);
  });

  testWidgets('deep links to sign-in recover to home when authenticated', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go(AuthRoute.path);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Sign in route'), findsNothing);
  });

  testWidgets('the bottom bar switches branches and highlights the tab', (
    tester,
  ) async {
    await pumpRouter(tester);

    expect(
      tester
          .widget<DsBottomNavigation>(find.byType(DsBottomNavigation))
          .selectedIndex,
      0,
    );
    expect(find.text('Hello, Test User'), findsOneWidget);
    expect(find.text('Test User'), findsNothing);

    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DsBottomNavigation>(find.byType(DsBottomNavigation))
          .selectedIndex,
      1,
    );
    expect(find.text('Menu route'), findsOneWidget);
    expect(find.text('Hello, Test User'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DsBottomNavigation>(find.byType(DsBottomNavigation))
          .selectedIndex,
      2,
    );
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('tester@example.org'), findsOneWidget);
    expect(find.text('Hello, Test User'), findsNothing);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DsBottomNavigation>(find.byType(DsBottomNavigation))
          .selectedIndex,
      0,
    );
    expect(find.text('Hello, Test User'), findsOneWidget);
    expect(find.text('Test User'), findsNothing);
  });

  testWidgets('the profile deep link opens the profile branch', (tester) async {
    final router = await pumpRouter(tester);

    router.go(ProfileRoute.path);
    await tester.pumpAndSettle();

    expect(find.text('Test User'), findsOneWidget);
    expect(
      tester
          .widget<DsBottomNavigation>(find.byType(DsBottomNavigation))
          .selectedIndex,
      2,
    );
  });

  testWidgets('anonymous visitors are redirected to sign-in', (tester) async {
    await pumpAuthRouter(tester, isAuthenticated: () => false);

    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
  });

  testWidgets('authenticated visitors never stay on sign-in', (tester) async {
    await pumpAuthRouter(tester, isAuthenticated: () => true);

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Hello, Test User'), findsOneWidget);
    expect(find.text('Sign in route'), findsNothing);
  });

  testWidgets('session changes re-evaluate the guard', (tester) async {
    var signedIn = false;
    final refresh = ChangeNotifier();
    addTearDown(refresh.dispose);

    await pumpAuthRouter(
      tester,
      isAuthenticated: () => signedIn,
      sessionRefresh: refresh,
    );
    expect(find.text('Sign in route'), findsOneWidget);

    signedIn = true;
    refresh.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Sign in route'), findsNothing);

    signedIn = false;
    refresh.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
  });

  testWidgets('the profile branch stays private after the session ends', (
    tester,
  ) async {
    var signedIn = true;
    final refresh = ChangeNotifier();
    addTearDown(refresh.dispose);

    final router = await pumpAuthRouter(
      tester,
      isAuthenticated: () => signedIn,
      sessionRefresh: refresh,
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Test User'), findsOneWidget);

    // The session ends while the profile branch is open.
    signedIn = false;
    refresh.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.text('Test User'), findsNothing);

    // A direct link after the sign-out cannot reveal the private data.
    router.go(ProfileRoute.path);
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.text('Test User'), findsNothing);
  });

  testWidgets('the edit profile screen stays private after the session ends', (
    tester,
  ) async {
    var signedIn = true;
    final refresh = ChangeNotifier();
    addTearDown(refresh.dispose);

    final router = await pumpAuthRouter(
      tester,
      isAuthenticated: () => signedIn,
      sessionRefresh: refresh,
    );

    router.go(EditProfileRoute.path);
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile Data'), findsOneWidget);

    // The session ends while the edit screen is open.
    signedIn = false;
    refresh.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.text('Edit Profile Data'), findsNothing);

    // A direct link after the sign-out cannot reveal the private data.
    router.go(EditProfileRoute.path);
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.text('Edit Profile Data'), findsNothing);
  });

  testWidgets('the security screen stays private after the session ends', (
    tester,
  ) async {
    var signedIn = true;
    final refresh = ChangeNotifier();
    addTearDown(refresh.dispose);

    final router = await pumpAuthRouter(
      tester,
      isAuthenticated: () => signedIn,
      sessionRefresh: refresh,
    );

    router.go(SecurityRoute.path);
    await tester.pumpAndSettle();
    expect(find.text('Security & Sessions'), findsOneWidget);

    // The session ends while the security screen is open.
    signedIn = false;
    refresh.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.text('Security & Sessions'), findsNothing);

    // A direct link after the sign-out cannot reveal the private screen.
    router.go(SecurityRoute.path);
    await tester.pumpAndSettle();
    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.text('Security & Sessions'), findsNothing);
  });
}
