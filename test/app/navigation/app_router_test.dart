import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = createAppRouter(
      notesBuilder: (_) => const SizedBox(),
      homeBuilder: (_) => HomeView(
        onOpenNotes: () {},
        isDarkMode: false,
        onDarkModeChanged: _noopThemeChange,
      ),
      loginBuilder: (_) => const Text('Sign in route'),
    );

    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    return router;
  }

  Future<GoRouter> pumpAuthRouter(
    WidgetTester tester, {
    required bool Function() isAuthenticated,
    ChangeNotifier? sessionRefresh,
  }) async {
    final router = createAppRouter(
      notesBuilder: (_) => const SizedBox(),
      homeBuilder: (_) => HomeView(
        onOpenNotes: () {},
        isDarkMode: false,
        onDarkModeChanged: _noopThemeChange,
      ),
      loginBuilder: (_) => const Text('Sign in route'),
      sessionRefresh: sessionRefresh,
      isAuthenticated: isAuthenticated,
    );

    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    return router;
  }

  testWidgets('the public home route renders the home feature', (tester) async {
    await pumpRouter(tester);

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Foundation ready'), findsOneWidget);
  });

  testWidgets('the home route keeps its public path and name', (tester) async {
    final router = await pumpRouter(tester);

    expect(HomeRoute.path, '/');
    expect(router.namedLocation(HomeRoute.name), HomeRoute.path);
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
    expect(find.text('Foundation ready'), findsOneWidget);
  });

  testWidgets('the sign-in route keeps its public path and name', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    expect(AuthRoute.path, '/login');
    expect(router.namedLocation(AuthRoute.name), AuthRoute.path);
  });

  testWidgets('deep links to sign-in recover to home while disabled', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go(AuthRoute.path);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Sign in route'), findsNothing);
  });

  testWidgets('anonymous visitors are redirected to sign-in', (tester) async {
    await pumpAuthRouter(tester, isAuthenticated: () => false);

    expect(find.text('Sign in route'), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
  });

  testWidgets('authenticated visitors never stay on sign-in', (tester) async {
    await pumpAuthRouter(tester, isAuthenticated: () => true);

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Foundation ready'), findsOneWidget);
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
}

void _noopThemeChange(bool _) {}
