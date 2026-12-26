import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_avatar_services.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_biometric_services.dart';

/// A session as [AuthRepository.restore] would publish it on a cold start.
AuthSession restoredSession() {
  final now = DateTime.now().toUtc();
  return AuthSession(
    user: AuthUser(
      id: 'user-fixture',
      name: 'Test User',
      email: 'tester@example.org',
      roles: const ['USER'],
    ),
    issuedAt: now.subtract(const Duration(minutes: 1)),
    expiresAt: now.add(const Duration(minutes: 15)),
    refreshExpiresAt: now.add(const Duration(days: 7)),
    sessionExpiresAt: now.add(const Duration(days: 30)),
  );
}

void main() {
  late FakeAuthRepository repo;
  late SessionController controller;
  late FakeBiometricAuthRepository auth;
  late FakeBiometricUnlockPreferences prefs;

  setUp(() {
    repo = FakeAuthRepository();
    controller = SessionController(repo);
    addTearDown(controller.dispose);
    auth = FakeBiometricAuthRepository();
    prefs = FakeBiometricUnlockPreferences();
  });

  BiometricGateController gate({bool enabled = true, bool restored = true}) {
    final gate = BiometricGateController(prefs, auth, () async {
      await controller.signOut();
    });
    addTearDown(gate.dispose);
    if (enabled) prefs.values['user-fixture'] = true;
    gate.start(sessionRestored: restored, userId: 'user-fixture');
    return gate;
  }

  Future<void> pumpApp(
    WidgetTester tester,
    BiometricGateController? gate,
  ) async {
    await tester.pumpWidget(
      App(
        themeViewModel: ThemeViewModel(),
        session: controller,
        createAuthViewModel: () => AuthViewModel(repo),
        createProfileViewModel: createFakeProfileViewModel,
        biometricGate: gate,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cold start with a restored session locks the private routes', (
    tester,
  ) async {
    repo.emit(restoredSession());
    auth.outcome = BiometricAuthOutcome.cancelled;
    final gateController = gate();
    expect(gateController.isLocked, isTrue);

    await pumpApp(tester, gateController);

    // The lock screen replaces every private route.
    expect(find.text('App locked'), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
    expect(find.byType(DsBottomNavigation), findsNothing);
    expect(find.text('Test User'), findsNothing);
    // The first display challenged once with the localized reason.
    expect(auth.reasons, ['Confirm your identity to open the app.']);
    expect(find.text('Biometric confirmation was cancelled.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a confirmed challenge unlocks the app', (tester) async {
    repo.emit(restoredSession());
    auth.outcome = BiometricAuthOutcome.authenticated;

    await pumpApp(tester, gate());

    expect(find.text('App locked'), findsNothing);
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('a session without restoration never locks', (tester) async {
    await pumpApp(tester, gate(restored: false));

    expect(find.text('App locked'), findsNothing);
    expect(find.text('Sign In'), findsOneWidget);
    expect(auth.reasons, isEmpty);
  });

  testWidgets('sign out from the lock screen returns to sign-in', (
    tester,
  ) async {
    repo.emit(restoredSession());
    repo.logoutOutcome = LogoutOutcome.unconfirmed;
    auth.outcome = BiometricAuthOutcome.cancelled;
    await pumpApp(tester, gate());

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    expect(find.text('App locked'), findsNothing);
    expect(find.text('Sign In'), findsOneWidget);
    expect(controller.session, isNull);
    expect(
      find.text('Signed out locally; server revocation was not confirmed.'),
      findsOneWidget,
    );
  });

  testWidgets('background return never re-challenges an unlocked app', (
    tester,
  ) async {
    repo.emit(restoredSession());
    auth.outcome = BiometricAuthOutcome.authenticated;
    await pumpApp(tester, gate());
    expect(find.byType(HomeView), findsOneWidget);
    expect(auth.reasons.length, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(auth.reasons.length, 1);
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('App locked'), findsNothing);

    // End the session so the expiry timer is cancelled before the test
    // invariant check.
    await controller.signOut();
    await tester.pumpAndSettle();
  });

  testWidgets('a locked gate survives backgrounding without a new challenge', (
    tester,
  ) async {
    repo.emit(restoredSession());
    auth.outcome = BiometricAuthOutcome.cancelled;
    await pumpApp(tester, gate());
    expect(auth.reasons.length, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(auth.reasons.length, 1);
    expect(find.text('App locked'), findsOneWidget);

    // End the session so the expiry timer is cancelled before the test
    // invariant check.
    await controller.signOut();
    await tester.pumpAndSettle();
  });
}
