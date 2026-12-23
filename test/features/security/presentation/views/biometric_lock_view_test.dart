import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/presentation/biometric_gate_controller.dart';
import 'package:app_flutter/features/security/presentation/views/biometric_lock_page.dart';
import 'package:app_flutter/features/security/presentation/views/biometric_lock_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_biometric_services.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  const userId = 'user-fixture';
  late FakeBiometricAuthRepository auth;
  late FakeBiometricUnlockPreferences prefs;

  setUp(() {
    auth = FakeBiometricAuthRepository();
    prefs = FakeBiometricUnlockPreferences();
  });

  BiometricGateController lockedGate() {
    final controller = BiometricGateController(prefs, auth, () async {});
    addTearDown(controller.dispose);
    prefs.values[userId] = true;
    controller.start(sessionRestored: true, userId: userId);
    expect(controller.isLocked, isTrue);
    return controller;
  }

  testWidgets('renders the lock guidance, retry and sign out', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: BiometricLockView(
          isUnlocking: false,
          feedback: BiometricGateFeedback.cancelled,
          canRetry: true,
          onRetry: () {},
          onSignOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('App locked'), findsOneWidget);
    expect(
      find.text('Confirm with biometrics to open the app.'),
      findsOneWidget,
    );
    expect(find.text('Biometric confirmation was cancelled.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
  });

  testWidgets('hides the retry while unlocking and when unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        home: BiometricLockView(
          isUnlocking: true,
          feedback: null,
          canRetry: true,
          onRetry: () {},
          onSignOut: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Sign Out'), findsOneWidget);

    await tester.pumpWidget(
      localizedApp(
        home: BiometricLockView(
          isUnlocking: false,
          feedback: BiometricGateFeedback.notAvailable,
          canRetry: false,
          onRetry: () {},
          onSignOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Biometrics are no longer available on this device.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Sign Out'), findsOneWidget);
  });

  testWidgets('the page challenges once on display and unlocks on retry', (
    tester,
  ) async {
    final gate = lockedGate();
    auth.outcome = BiometricAuthOutcome.cancelled;

    await tester.pumpWidget(
      localizedApp(home: BiometricLockPage(controller: gate)),
    );
    await tester.pumpAndSettle();

    expect(find.text('App locked'), findsOneWidget);
    expect(auth.reasons, ['Confirm your identity to open the app.']);
    expect(gate.isLocked, isTrue);
    expect(gate.feedback, BiometricGateFeedback.cancelled);

    // The retry challenges again and a confirmation lifts the gate.
    auth.outcome = BiometricAuthOutcome.authenticated;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(auth.reasons.length, 2);
    expect(gate.isLocked, isFalse);
  });

  testWidgets('the page sign out ends the session and lifts the gate', (
    tester,
  ) async {
    var signOuts = 0;
    final gate = BiometricGateController(prefs, auth, () async {
      signOuts++;
    });
    addTearDown(gate.dispose);
    prefs.values[userId] = true;
    gate.start(sessionRestored: true, userId: userId);
    auth.outcome = BiometricAuthOutcome.cancelled;

    await tester.pumpWidget(
      localizedApp(home: BiometricLockPage(controller: gate)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    expect(signOuts, 1);
    expect(gate.isLocked, isFalse);
  });

  testWidgets('fits compact screen, large text and dark theme', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 540),
            textScaler: TextScaler.linear(1.5),
          ),
          child: BiometricLockView(
            isUnlocking: false,
            feedback: BiometricGateFeedback.failed,
            canRetry: true,
            onRetry: () {},
            onSignOut: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('App locked'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
  });

  testWidgets(
    'renders lock screen guidance in Portuguese and disables sign out',
    (tester) async {
      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('pt', 'BR'),
          home: BiometricLockView(
            isUnlocking: false,
            isSigningOut: true,
            feedback: BiometricGateFeedback.permanentlyLockedOut,
            canRetry: false,
            onRetry: () {},
            onSignOut: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('App bloqueado'), findsOneWidget);
      expect(
        find.text(
          'A biometria está bloqueada. Desbloqueie o dispositivo nas configurações ou saia e entre com e-mail e senha.',
        ),
        findsOneWidget,
      );
      expect(find.text('Tentar novamente'), findsNothing);
      final signOutButton = tester.widget<TextButton>(find.byType(TextButton));
      expect(signOutButton.onPressed, isNull);
    },
  );
}
