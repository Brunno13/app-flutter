import 'dart:async';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_repository.dart';

const unconfirmedRevocationText =
    'Signed out locally; server revocation was not confirmed.';

Future<void> signIn(WidgetTester tester, FakeAuthRepository repository) async {
  await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
  await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
  await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
  await tester.pumpAndSettle();
  expect(repository.logins, isNotEmpty);
}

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

    await signIn(tester, repository);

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
    // A confirmed revocation stays quiet.
    expect(find.textContaining('revocation'), findsNothing);

    await repository.login(email: 'other@example.org', password: 'fixture');
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    offset = const Duration(hours: 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    // The expired access found no renewal: the session is over.
    expect(repository.renewals, 1);
    expect(repository.currentSession, isNull);
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('reports an unconfirmed server revocation on sign out', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    repository.logoutOutcome = LogoutOutcome.unconfirmed;
    final gate = Completer<void>();
    repository.logoutGate = gate;
    final session = SessionController(repository);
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

    await signIn(tester, repository);
    expect(find.byType(HomeView), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pumpAndSettle();

    // The local session ended and the user is informed that the server
    // did not confirm the revocation.
    expect(repository.logouts, 1);
    expect(find.byType(LoginView), findsOneWidget);
    // Simulate a reply arriving only after Home has been disposed.
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(unconfirmedRevocationText), findsOneWidget);

    // Let the snackbar lifetime finish so no timer is pending at the end.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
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
