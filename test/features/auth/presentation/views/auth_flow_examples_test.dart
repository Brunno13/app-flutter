import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_avatar_services.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  group('DS-3 Flow 1 — CreateAccountView and ResetPasswordView', () {
    testWidgets(
      'CreateAccountView validates fields and shows predicted service unavailable error on valid submit',
      (tester) async {
        var returnedToSignIn = false;
        await tester.pumpWidget(
          localizedApp(
            home: CreateAccountView(onSignIn: () => returnedToSignIn = true),
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(4));

        // Submit stays disabled while empty.
        final submitFinder = find.widgetWithText(ElevatedButton, 'Sign Up');
        expect(tester.widget<ElevatedButton>(submitFinder).onPressed, isNull);

        // Enter invalid values and trigger validation errors.
        await tester.enterText(fields.at(0), 'A');
        await tester.enterText(fields.at(1), 'not-an-email');
        await tester.enterText(fields.at(2), '1234');
        await tester.enterText(fields.at(3), 'different');
        await tester.pump();

        await tester.ensureVisible(submitFinder);
        await tester.tap(submitFinder);
        await tester.pump();

        expect(find.text('Enter at least 2 characters.'), findsOneWidget);
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(
          find.text('Password must be at least 15 characters.'),
          findsOneWidget,
        );
        expect(find.text('Passwords do not match.'), findsOneWidget);
        expect(find.byType(DsAlert), findsNothing);
        expect(find.byType(AppBar), findsNothing);

        // Password exceeding 72 UTF-8 bytes fails local policy check.
        final tooLongPassword = 'a' * 73;
        await tester.enterText(fields.at(0), 'Alex Silva');
        await tester.enterText(fields.at(1), 'alex@example.org');
        await tester.enterText(fields.at(2), tooLongPassword);
        await tester.enterText(fields.at(3), tooLongPassword);
        await tester.pump();
        await tester.ensureVisible(submitFinder);
        await tester.tap(submitFinder);
        await tester.pump();
        expect(
          find.text('Password exceeds the 72-byte UTF-8 limit.'),
          findsOneWidget,
        );
        expect(find.byType(DsAlert), findsNothing);

        // Fix all fields (15+ chars, <= 72 UTF-8 bytes) and submit -> predicted
        // error with title, and password fields are cleared for memory hygiene.
        await tester.enterText(fields.at(2), 'StrongPassword123');
        await tester.enterText(fields.at(3), 'StrongPassword123');
        await tester.pump();

        await tester.ensureVisible(submitFinder);
        await tester.tap(submitFinder);
        await tester.pump();

        expect(find.byType(DsAlert), findsOneWidget);
        expect(find.text('Service unavailable'), findsOneWidget);
        expect(
          find.text(
            'The service is not responding right now. Check your connection and try again.',
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<TextField>(fields.at(2)).controller?.text,
          isEmpty,
        );
        expect(
          tester.widget<TextField>(fields.at(3)).controller?.text,
          isEmpty,
        );

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));
        expect(returnedToSignIn, isTrue);
      },
    );

    testWidgets(
      'ResetPasswordView validates email and shows predicted service unavailable error in Portuguese',
      (tester) async {
        var backTapped = false;
        await tester.pumpWidget(
          localizedApp(
            locale: const Locale('pt', 'BR'),
            home: ResetPasswordView(onBackToLogin: () => backTapped = true),
          ),
        );
        await tester.pumpAndSettle();

        final field = find.byType(TextField);
        final sendFinder = find.widgetWithText(ElevatedButton, 'Enviar link');
        expect(tester.widget<ElevatedButton>(sendFinder).onPressed, isNull);

        await tester.enterText(field, 'invalido');
        await tester.pump();
        await tester.tap(sendFinder);
        await tester.pump();
        expect(
          find.text('Informe um endereço de e-mail válido.'),
          findsOneWidget,
        );
        expect(find.byType(DsAlert), findsNothing);

        await tester.enterText(field, 'alex@example.org');
        await tester.pump();
        await tester.tap(sendFinder);
        await tester.pump();
        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(DsAlert), findsOneWidget);
        expect(find.text('Serviço indisponível'), findsOneWidget);
        expect(
          find.text(
            'O serviço não está respondendo no momento. Verifique sua conexão e tente novamente.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Voltar para entrar'));
        expect(backTapped, isTrue);
      },
    );

    testWidgets(
      'App navigates between Login, ResetPassword and CreateAccount',
      (tester) async {
        final repo = FakeAuthRepository();
        final session = SessionController(repo);
        addTearDown(session.dispose);

        await tester.pumpWidget(
          App(
            themeViewModel: ThemeViewModel(),
            session: session,
            createAuthViewModel: () => AuthViewModel(repo),
            createProfileViewModel: createFakeProfileViewModel,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginView), findsOneWidget);

        await tester.tap(find.text('Forgot password?'));
        await tester.pumpAndSettle();
        expect(find.byType(ResetPasswordView), findsOneWidget);

        await tester.tap(find.text('Back to Login'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);

        await tester.ensureVisible(find.text('Sign Up'));
        await tester.tap(find.text('Sign Up'));
        await tester.pumpAndSettle();
        expect(find.byType(CreateAccountView), findsOneWidget);

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);
      },
    );
  });
}
