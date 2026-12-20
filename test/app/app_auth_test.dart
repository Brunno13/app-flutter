import 'dart:async';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_notes_repository.dart';

import 'package:app_flutter/features/note/note.dart';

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
  for (final outcome in ['renewed', 'rejected', 'logout']) {
    testWidgets('pending renewal suspends notes until $outcome', (
      tester,
    ) async {
      final repo = FakeAuthRepository();
      final notes = FakeNotesRepository();
      var offset = Duration.zero;
      final controller = SessionController(
        repo,
        now: () => DateTime.now().add(offset),
      );
      addTearDown(controller.dispose);
      var created = 0;
      late NotesViewModel model;
      await tester.pumpWidget(
        App(
          themeViewModel: ThemeViewModel(),
          session: controller,
          createAuthViewModel: () => AuthViewModel(repo),
          createNotesViewModel: () {
            created++;
            return model = NotesViewModel(notes);
          },
        ),
      );
      await tester.pumpAndSettle();
      await signIn(tester, repo);
      final original = repo.currentSession!;
      if (outcome != 'logout') {
        await tester.tap(find.text('Notes'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
        expect(notes.added, hasLength(1));
      }
      final gate = Completer<void>();
      repo.renewGate = gate;
      offset = const Duration(minutes: 16);
      controller.revalidate();
      await tester.pumpAndSettle();
      expect(find.text('Renewing session…'), findsOneWidget);
      if (outcome == 'logout') {
        await tester.tap(find.text('Notes'));
        await tester.pumpAndSettle();
        expect(created, 0);
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);
      } else {
        expect(find.byIcon(Icons.add), findsNothing);
        notes.emit(const []);
        await model.addNote(title: 'blocked', body: '');
        await model.deleteNote(1);
        await tester.pump();
        expect(notes.added, hasLength(1));
        expect(notes.deleted, isEmpty);
        expect(model.notes.single.title, "Note 1");
        expect(model.writeFailed, isFalse);
      }
      if (outcome == 'renewed') {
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
      if (outcome == 'renewed') {
        expect(created, 1);
        expect(find.text('No notes yet'), findsOneWidget);
        expect(model.readFailed, isFalse);
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
        expect(notes.added, hasLength(2));
        await controller.signOut();
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);
      } else {
        expect(find.byType(LoginView), findsOneWidget);
      }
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
            createNotesViewModel: () => throw StateError('unexpected'),
          ),
        );
        await tester.pumpAndSettle();
        await signIn(tester, repo);
        await tester.tap(find.text('Sign out'));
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
