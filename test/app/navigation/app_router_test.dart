import 'package:app_flutter/app/navigation/app_router.dart';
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
}

void _noopThemeChange(bool _) {}
