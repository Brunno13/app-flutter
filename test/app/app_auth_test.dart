import 'dart:async';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_avatar_services.dart';
import '../helpers/fake_auth_repository.dart';

const unconfirmedRevocationText =
    'Signed out locally; server revocation was not confirmed.';

Future<void> signIn(
  WidgetTester tester,
  FakeAuthRepository repository, {
  String email = 'tester@example.org',
}) async {
  await tester.enterText(find.byType(TextField).at(0), email);
  await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
  await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
  await tester.pumpAndSettle();
  expect(repository.logins, isNotEmpty);
}

/// Opens the Profile tab of the bottom navigation bar.
Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Sign Out'));
  await tester.pumpAndSettle();
}

void main() {
  for (final end in ['renewed', 'rejected', 'logout']) {
    testWidgets('session handles pending renewal and $end', (tester) async {
      final repo = FakeAuthRepository();
      var offset = Duration.zero;
      final controller = SessionController(
        repo,
        now: () => DateTime.now().add(offset),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        App(
          themeViewModel: ThemeViewModel(),
          session: controller,
          createAuthViewModel: () => AuthViewModel(repo),
          createProfileViewModel: createFakeProfileViewModel,
        ),
      );
      await tester.pumpAndSettle();
      await signIn(tester, repo);
      final original = repo.currentSession!;
      final gate = Completer<void>();
      repo.renewGate = gate;
      offset = const Duration(minutes: 16);
      controller.revalidate();
      await tester.pumpAndSettle();
      expect(controller.isRenewing, isTrue);
      expect(find.byType(HomeView), findsOneWidget);
      if (end == 'logout') {
        await openProfile(tester);
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);
      } else if (end == 'renewed') {
        repo.renewalSession = AuthSession(
          user: original.user,
          issuedAt: original.issuedAt,
          expiresAt: original.expiresAt.add(offset),
          sessionExpiresAt: original.sessionExpiresAt,
          refreshExpiresAt: original.refreshExpiresAt,
        );
      }
      gate.complete();
      await tester.pumpAndSettle();
      expect(repo.renewals, 1);
      if (end == 'renewed') {
        expect(find.byType(HomeView), findsOneWidget);
        await controller.signOut();
        await tester.pumpAndSettle();
      }
      expect(find.byType(LoginView), findsOneWidget);
    });
  }
  for (final local in [LocalCleanup.failed, LocalCleanup.blocked]) {
    for (final remote in [Revocation.confirmed, Revocation.unconfirmed]) {
      testWidgets('logout warning for $remote and $local', (tester) async {
        final repo = FakeAuthRepository()
          ..logoutOutcome = LogoutOutcome(remote, local);
        final controller = SessionController(repo);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          App(
            themeViewModel: ThemeViewModel(),
            session: controller,
            createAuthViewModel: () => AuthViewModel(repo),
            createProfileViewModel: createFakeProfileViewModel,
          ),
        );
        await tester.pumpAndSettle();
        await signIn(tester, repo);
        await openProfile(tester);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Out'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('revocation'),
          remote == Revocation.confirmed ? findsNothing : findsOneWidget,
        );
        expect(
          find.textContaining(
            local == LocalCleanup.blocked ? 'were blocked' : 'remove or block',
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
      });
    }
  }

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
        session: session,
        createAuthViewModel: () => AuthViewModel(repository),
        createProfileViewModel: createFakeProfileViewModel,
      ),
    );
    await tester.pumpAndSettle();

    // Anonymous: the router opened the sign-in route.
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);

    await signIn(tester, repository);

    // Authenticated: home greets the person and the shell offers the tabs.
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('Welcome, Test User!'), findsOneWidget);

    // The Profile tab shows the session identity and the sign-out action.
    await openProfile(tester);
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('tester@example.org'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign Out'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Out'));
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
        session: session,
        createAuthViewModel: () => AuthViewModel(repository),
        createProfileViewModel: createFakeProfileViewModel,
      ),
    );
    await tester.pumpAndSettle();

    await signIn(tester, repository);
    expect(find.byType(HomeView), findsOneWidget);
    await openProfile(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Out'));
    await tester.pumpAndSettle();

    // The local session ended and the user is informed that the server
    // did not confirm the revocation.
    expect(repository.logouts, 1);
    expect(find.byType(LoginView), findsOneWidget);
    // Simulate a reply arriving only after the Profile screen was disposed.
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(unconfirmedRevocationText), findsOneWidget);

    // Let the snackbar lifetime finish so no timer is pending at the end.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a slow revocation never blocks sign-out of the next session', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final gate = Completer<void>();
    repo.logoutGate = gate;
    final controller = SessionController(repo);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      App(
        themeViewModel: ThemeViewModel(),
        session: controller,
        createAuthViewModel: () => AuthViewModel(repo),
        createProfileViewModel: createFakeProfileViewModel,
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await signIn(tester, repo, email: 'account$i@example.org');
      await openProfile(tester);
      await tester.tap(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginView), findsOneWidget);
      repo.logoutGate = null;
    }
    gate.complete();
    await tester.pumpAndSettle();
    expect(repo.logouts, 2);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsNothing);
  });

  testWidgets(
    'failed profile cleanup is visible even when credentials were erased',
    (tester) async {
      final repo = FakeAuthRepository()
        ..logoutOutcome = const LogoutOutcome(
          Revocation.confirmed,
          LocalCleanup.cleared,
          profileCleared: false,
        );
      final controller = SessionController(repo);
      addTearDown(controller.dispose);
      final theme = ThemeViewModel();
      await tester.pumpWidget(
        App(
          themeViewModel: theme,
          session: controller,
          createAuthViewModel: () => AuthViewModel(repo),
          createProfileViewModel: createFakeProfileViewModel,
        ),
      );
      await tester.pumpAndSettle();
      await signIn(tester, repo);
      await openProfile(tester);
      await tester.tap(find.text('DARK'));
      await tester.pumpAndSettle();
      expect(theme.themeMode, ThemeMode.dark);
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(theme.themeMode, ThemeMode.light);
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.textContaining('saved profile'), findsOneWidget);
      expect(find.textContaining('revocation'), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    },
  );
}
