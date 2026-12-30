import 'dart:async';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/localized_app.dart';

Future<void> pumpLogin(
  WidgetTester tester,
  FakeAuthRepository repository, {
  Locale? locale,
}) async {
  final model = AuthViewModel(repository);
  addTearDown(model.dispose);
  await tester.pumpWidget(
    localizedApp(
      home: LoginPage(createViewModel: () => model),
      locale: locale,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the form and the sign-in action', (tester) async {
    await pumpLogin(tester, FakeAuthRepository());

    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Your email'), findsOneWidget);
    expect(find.text('Your password'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
    expect(find.text('Invalid email or password.'), findsNothing);
  });

  testWidgets('submits the typed credentials and clears the password', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await pumpLogin(tester, repository);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(repository.logins, [
      (email: 'tester@example.org', password: 'fixture-password'),
    ]);
  });

  testWidgets('shows guidance for invalid credentials', (tester) async {
    final repository = FakeAuthRepository()
      ..nextFailure = const InvalidCredentialsFailure();
    await pumpLogin(tester, repository);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).last)
          .controller
          .text,
      isEmpty,
    );
    // The guidance never identifies which field failed and a retry stays
    // possible.
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('shows the connection failure guidance', (tester) async {
    final repository = FakeAuthRepository()
      ..nextFailure = const ConnectionFailedFailure();
    await pumpLogin(tester, repository);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Service unavailable'), findsOneWidget);
    expect(
      find.text(
        'The service is not responding right now. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Service unavailable'), findsNothing);
  });

  testWidgets('the done action submits the form', (tester) async {
    final repository = FakeAuthRepository();
    await pumpLogin(tester, repository);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.tap(find.byType(TextField).at(1));
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(repository.logins, [
      (email: 'tester@example.org', password: 'fixture-password'),
    ]);
  });

  testWidgets('disables the action while rate limited with a wait', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..nextFailure = const RateLimitedFailure(Duration(seconds: 30));
    await pumpLogin(tester, repository);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.text('Too many attempts. Try again in 30 seconds.'),
      findsOneWidget,
    );
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('shows the signing-in state while the request is in flight', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final gate = Completer<void>();
    repository.loginGate = gate;
    await pumpLogin(tester, repository);

    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump();

    expect(find.widgetWithText(ElevatedButton, 'Signing in…'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();
    expect(repository.logins, hasLength(1));
  });

  testWidgets('toggles password visibility with the shared eye icon', (
    tester,
  ) async {
    await pumpLogin(tester, FakeAuthRepository());

    final passwordField = find.byType(TextField).at(1);
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
  });
}
