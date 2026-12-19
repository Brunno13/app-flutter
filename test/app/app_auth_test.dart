import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_repository.dart';

void main() {
  testWidgets('signs in, sees the session on home and signs out', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    var offset = Duration.zero;
    final session = SessionController(
      repository,
      now: () => DateTime.now().add(offset),
    );
    addTearDown(session.dispose);

    await tester.pumpWidget(
      App(
        themeViewModel: ThemeViewModel(),
        createNotesViewModel: () => throw StateError('Notes should stay lazy'),
        session: session,
        createAuthViewModel: () => AuthViewModel(repository),
      ),
    );
    await tester.pumpAndSettle();

    // Anonymous: the router opened the sign-in route.
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    // Authenticated: home shows the session and the sign-out control.
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Signed in'), findsOneWidget);
    expect(find.text('tester@example.org'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Sign out'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pumpAndSettle();

    // The local session ended and the router returned to sign-in.
    expect(repository.logouts, 1);
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);

    await repository.login(email: 'other@example.org', password: 'fixture');
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    offset = const Duration(hours: 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(repository.currentSession, isNull);
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('the offline app stays unchanged without a session', (
    tester,
  ) async {
    await tester.pumpWidget(
      App(
        themeViewModel: ThemeViewModel(),
        createNotesViewModel: () => throw StateError('Notes should stay lazy'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Foundation ready'), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Sign out'), findsNothing);
  });
}
