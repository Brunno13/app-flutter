import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/presentation/biometric_gate_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_biometric_services.dart';

void main() {
  const userId = 'user-fixture';
  late FakeBiometricAuthRepository auth;
  late FakeBiometricUnlockPreferences prefs;
  var signOuts = 0;

  setUp(() {
    auth = FakeBiometricAuthRepository();
    prefs = FakeBiometricUnlockPreferences();
    signOuts = 0;
  });

  BiometricGateController gateWith({
    required bool sessionRestored,
    String? id = userId,
    bool? enabled,
  }) {
    final controller = BiometricGateController(prefs, auth, () async {
      signOuts++;
    });
    addTearDown(controller.dispose);
    if (enabled != null && id != null) prefs.values[id] = enabled;
    controller.start(sessionRestored: sessionRestored, userId: id);
    return controller;
  }

  group('cold start', () {
    test('locks only a restored session with the unlock enabled', () {
      expect(gateWith(sessionRestored: false, enabled: true).isLocked, isFalse);
      expect(gateWith(sessionRestored: true, enabled: false).isLocked, isFalse);
      expect(gateWith(sessionRestored: true).isLocked, isFalse);
      expect(gateWith(sessionRestored: true, enabled: true).isLocked, isTrue);
    });

    test(
      'a preference that cannot be read fails closed and recovers',
      () async {
        prefs.readFails = true;
        final gate = gateWith(sessionRestored: true, enabled: true);
        expect(gate.isLocked, isTrue);
        expect(gate.readFailed, isTrue);
        expect(gate.feedback, BiometricGateFeedback.readFailed);
        expect(gate.canRetry, isTrue);

        // Automatic first-display attempt stays idle while in read-error state.
        await gate.unlockOnce(localizedReason: 'r');
        expect(auth.reasons, isEmpty);

        // A retry while storage is still failing stays locked with guidance.
        await gate.unlock(localizedReason: 'r');
        expect(gate.isLocked, isTrue);
        expect(gate.feedback, BiometricGateFeedback.readFailed);

        // Once storage recovers with the preference disabled, retry unlocks.
        prefs.readFails = false;
        prefs.values[userId] = false;
        await gate.unlock(localizedReason: 'r');
        expect(gate.isLocked, isFalse);
        expect(gate.readFailed, isFalse);
        expect(gate.feedback, isNull);
      },
    );

    test(
      'a recovered read with unlock enabled prompts for biometrics',
      () async {
        prefs.readFails = true;
        final gate = gateWith(sessionRestored: true, enabled: true);
        expect(gate.readFailed, isTrue);

        prefs.readFails = false;
        prefs.values[userId] = true;
        auth.outcome = BiometricAuthOutcome.authenticated;
        await gate.unlock(localizedReason: 'recovered');
        expect(auth.reasons, ['recovered']);
        expect(gate.isLocked, isFalse);
        expect(gate.readFailed, isFalse);
      },
    );

    test('evaluates exactly once per process', () {
      final gate = gateWith(sessionRestored: false);
      prefs.values[userId] = true;
      gate.start(sessionRestored: true, userId: userId);
      expect(gate.isLocked, isFalse);
    });
  });

  group('unlock attempts', () {
    test('the first display challenges once and later taps retry', () async {
      final gate = gateWith(sessionRestored: true, enabled: true);
      auth.outcome = BiometricAuthOutcome.cancelled;
      await gate.unlockOnce(localizedReason: 'first');
      await gate.unlockOnce(localizedReason: 'second');
      expect(auth.reasons, ['first']);
      await gate.unlock(localizedReason: 'retry');
      expect(auth.reasons, ['first', 'retry']);
      expect(gate.isLocked, isTrue);
    });

    test('an unlocked gate never challenges', () async {
      final gate = gateWith(sessionRestored: true, enabled: false);
      await gate.unlockOnce(localizedReason: 'r');
      await gate.unlock(localizedReason: 'r');
      expect(auth.reasons, isEmpty);
    });

    test('a confirmed challenge lifts the gate', () async {
      final gate = gateWith(sessionRestored: true, enabled: true);
      auth.outcome = BiometricAuthOutcome.authenticated;
      await gate.unlock(localizedReason: 'r');
      expect(gate.isLocked, isFalse);
      expect(gate.feedback, isNull);
      expect(gate.isUnlocking, isFalse);
    });

    const failures = {
      BiometricAuthOutcome.cancelled: BiometricGateFeedback.cancelled,
      BiometricAuthOutcome.failed: BiometricGateFeedback.failed,
      BiometricAuthOutcome.lockedOut: BiometricGateFeedback.lockedOut,
    };
    for (final entry in failures.entries) {
      test(
        '${entry.key.name} keeps the app locked and offers a retry',
        () async {
          final gate = gateWith(sessionRestored: true, enabled: true);
          auth.outcome = entry.key;
          await gate.unlock(localizedReason: 'r');
          expect(gate.isLocked, isTrue);
          expect(gate.feedback, entry.value);
          expect(gate.canRetry, isTrue);
        },
      );
    }

    test('permanent lockout keeps the app locked without retry', () async {
      final gate = gateWith(sessionRestored: true, enabled: true);
      auth.outcome = BiometricAuthOutcome.permanentlyLockedOut;
      await gate.unlock(localizedReason: 'r');
      expect(gate.isLocked, isTrue);
      expect(gate.feedback, BiometricGateFeedback.permanentlyLockedOut);
      expect(gate.canRetry, isFalse);
    });

    test('removed biometrics keep the app locked without a retry', () async {
      final gate = gateWith(sessionRestored: true, enabled: true);
      auth.outcome = BiometricAuthOutcome.notAvailable;
      auth.availabilityResult = BiometricAvailability.notEnrolled;
      await gate.unlock(localizedReason: 'r');
      expect(gate.isLocked, isTrue);
      expect(gate.feedback, BiometricGateFeedback.notAvailable);
      expect(gate.canRetry, isFalse);
      // Retrying is inert while the biometrics are gone.
      await gate.unlock(localizedReason: 'r');
      expect(gate.isLocked, isTrue);
    });

    test(
      'an unexpected error keeps the app locked with the generic feedback',
      () async {
        final gate = gateWith(sessionRestored: true, enabled: true);
        auth.authenticateFailure = StateError('boom');
        await gate.unlock(localizedReason: 'r');
        expect(gate.isLocked, isTrue);
        expect(gate.feedback, BiometricGateFeedback.failed);
      },
    );

    test('notifies the listeners on every state change', () async {
      final gate = gateWith(sessionRestored: true, enabled: true);
      var notifications = 0;
      gate.addListener(() => notifications++);
      auth.outcome = BiometricAuthOutcome.cancelled;
      await gate.unlock(localizedReason: 'r');
      expect(notifications, greaterThan(0));
    });
  });

  group('session boundaries', () {
    test('release lifts the gate and resets the feedback', () async {
      final gate = gateWith(sessionRestored: true, enabled: true);
      auth.outcome = BiometricAuthOutcome.cancelled;
      await gate.unlock(localizedReason: 'r');
      expect(gate.isLocked, isTrue);
      gate.release();
      expect(gate.isLocked, isFalse);
      expect(gate.feedback, isNull);
      expect(gate.canRetry, isTrue);
    });

    test(
      'sign out ends the session through the callback and lifts the gate',
      () async {
        final gate = gateWith(sessionRestored: true, enabled: true);
        await gate.signOut();
        expect(signOuts, 1);
        expect(gate.isLocked, isFalse);
      },
    );

    test(
      'sign out uses an override action and ignores concurrent taps',
      () async {
        var overrideCalls = 0;
        final gate = gateWith(sessionRestored: true, enabled: true);
        await Future.wait([
          gate.signOut(
            action: () async {
              overrideCalls++;
              await Future<void>.delayed(Duration.zero);
            },
          ),
          gate.signOut(action: () async => overrideCalls++),
        ]);
        expect(overrideCalls, 1);
        expect(signOuts, 0);
        expect(gate.isLocked, isFalse);
        expect(gate.isSigningOut, isFalse);
      },
    );
  });
}
