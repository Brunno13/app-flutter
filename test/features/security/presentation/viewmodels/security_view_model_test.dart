import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_biometric_services.dart';

void main() {
  const userId = 'user-fixture';
  late FakeBiometricAuthRepository auth;
  late FakeBiometricUnlockPreferences prefs;
  late SecurityViewModel model;

  setUp(() {
    auth = FakeBiometricAuthRepository();
    prefs = FakeBiometricUnlockPreferences();
    model = SecurityViewModel(prefs, auth, userId);
  });

  tearDown(() => model.dispose());

  test('load reads the preference and the strict availability', () async {
    prefs.values[userId] = true;
    await model.load();
    expect(model.biometricEnabled, isTrue);
    expect(model.availability, BiometricAvailability.available);
    expect(model.switchIsOn, isTrue);
    expect(model.canToggle, isTrue);
    expect(model.isLoading, isFalse);
    expect(model.feedback, isNull);
  });

  test(
    'a failed preference read reports feedback and disables toggle',
    () async {
      prefs.readFails = true;
      await model.load();
      expect(model.readFailed, isTrue);
      expect(model.biometricEnabled, isFalse);
      expect(model.availability, BiometricAvailability.available);
      expect(model.feedback, SecurityFeedback.readFailed);
      expect(model.canToggle, isFalse);
      await model.setBiometricEnabled(true, localizedReason: 'r');
      expect(auth.reasons, isEmpty);
      expect(prefs.writes, isEmpty);
    },
  );

  test('refreshAvailability updates capability after initial load', () async {
    await model.load();
    expect(model.canToggle, isTrue);
    auth.availabilityResult = BiometricAvailability.notEnrolled;
    await model.refreshAvailability();
    expect(model.availability, BiometricAvailability.notEnrolled);
    expect(model.canToggle, isFalse);
  });

  test('permanent lockout reports permanentlyLockedOut feedback', () async {
    await model.load();
    auth.outcome = BiometricAuthOutcome.permanentlyLockedOut;
    await model.setBiometricEnabled(true, localizedReason: 'r');
    expect(model.feedback, SecurityFeedback.permanentlyLockedOut);
    expect(model.biometricEnabled, isFalse);
    expect(prefs.writes, isEmpty);
  });

  test('the switch stays off and inert without strict availability', () async {
    prefs.values[userId] = true;
    auth.availabilityResult = BiometricAvailability.notEnrolled;
    await model.load();
    expect(model.switchIsOn, isFalse);
    expect(model.canToggle, isFalse);
    await model.setBiometricEnabled(false, localizedReason: 'r');
    expect(auth.reasons, isEmpty);
    expect(prefs.writes, isEmpty);
  });

  test(
    'enabling requires a confirmed biometric and writes the preference',
    () async {
      await model.load();
      await model.setBiometricEnabled(true, localizedReason: 'toggle-reason');
      expect(auth.reasons, ['toggle-reason']);
      expect(prefs.writes, ['$userId:true']);
      expect(model.biometricEnabled, isTrue);
      expect(model.feedback, isNull);
      expect(model.isConfirming, isFalse);
    },
  );

  test(
    'disabling requires a confirmed biometric and writes the preference',
    () async {
      prefs.values[userId] = true;
      await model.load();
      await model.setBiometricEnabled(false, localizedReason: 'r');
      expect(auth.reasons, ['r']);
      expect(prefs.writes, ['$userId:false']);
      expect(model.biometricEnabled, isFalse);
    },
  );

  const preserved = {
    BiometricAuthOutcome.cancelled: SecurityFeedback.cancelled,
    BiometricAuthOutcome.failed: SecurityFeedback.failed,
    BiometricAuthOutcome.lockedOut: SecurityFeedback.lockedOut,
  };
  for (final entry in preserved.entries) {
    test(
      '${entry.key.name} keeps the previous state and reports feedback',
      () async {
        prefs.values[userId] = true;
        await model.load();
        auth.outcome = entry.key;
        await model.setBiometricEnabled(false, localizedReason: 'r');
        expect(prefs.writes, isEmpty);
        expect(model.biometricEnabled, isTrue);
        expect(model.feedback, entry.value);
        expect(model.isConfirming, isFalse);
      },
    );
  }

  test(
    'removed biometrics mid-flow disable the switch with guidance',
    () async {
      await model.load();
      auth.outcome = BiometricAuthOutcome.notAvailable;
      auth.availabilityResult = BiometricAvailability.notEnrolled;
      await model.setBiometricEnabled(true, localizedReason: 'r');
      expect(model.feedback, SecurityFeedback.notAvailable);
      expect(model.availability, BiometricAvailability.notEnrolled);
      expect(model.canToggle, isFalse);
      expect(prefs.writes, isEmpty);
    },
  );

  test('a failed write warns and keeps the previous value', () async {
    await model.load();
    prefs.writeFails = true;
    await model.setBiometricEnabled(true, localizedReason: 'r');
    expect(model.feedback, SecurityFeedback.saveFailed);
    expect(model.biometricEnabled, isFalse);
    expect(model.isConfirming, isFalse);
  });

  test('an unexpected confirmation error fails closed', () async {
    await model.load();
    auth.authenticateFailure = StateError('boom');
    await model.setBiometricEnabled(true, localizedReason: 'r');
    expect(model.feedback, SecurityFeedback.failed);
    expect(prefs.writes, isEmpty);
    expect(model.biometricEnabled, isFalse);
  });

  test('late responses after dispose are discarded', () async {
    final pending = model.load();
    model.dispose();
    await pending;
    expect(model.availability, isNull);
    expect(model.biometricEnabled, isFalse);
  });
}
