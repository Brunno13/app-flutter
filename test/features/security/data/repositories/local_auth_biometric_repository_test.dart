import 'package:app_flutter/features/security/data/repositories/local_auth_biometric_repository.dart';
import 'package:app_flutter/features/security/data/repositories/local_auth_facade.dart';
import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

/// Scriptable [LocalAuthFacade]: host tests never reach the plugin.
class _FakeLocalAuthFacade implements LocalAuthFacade {
  bool supported = true;
  bool canCheck = true;
  List<BiometricType> enrolled = const [BiometricType.fingerprint];
  bool authenticated = true;

  /// Failure thrown by the availability queries.
  Object? availabilityError;

  /// Failure thrown by [authenticate].
  Object? authenticateError;

  String? lastReason;
  bool? lastBiometricOnly;

  @override
  Future<bool> isDeviceSupported() async {
    final error = availabilityError;
    if (error != null) throw error;
    return supported;
  }

  @override
  Future<bool> canCheckBiometrics() async {
    final error = availabilityError;
    if (error != null) throw error;
    return canCheck;
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    final error = availabilityError;
    if (error != null) throw error;
    return enrolled;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
  }) async {
    lastReason = localizedReason;
    lastBiometricOnly = biometricOnly;
    final error = authenticateError;
    if (error != null) throw error;
    return authenticated;
  }
}

void main() {
  late _FakeLocalAuthFacade facade;
  late LocalAuthBiometricRepository repository;

  setUp(() {
    facade = _FakeLocalAuthFacade();
    repository = LocalAuthBiometricRepository(facade: facade);
  });

  group('availability', () {
    test(
      'requires hardware, an enabled check and one enrolled biometric',
      () async {
        expect(
          await repository.availability(),
          BiometricAvailability.available,
        );
        facade.supported = false;
        expect(
          await repository.availability(),
          BiometricAvailability.noHardware,
        );
        facade.supported = true;
        facade.canCheck = false;
        expect(
          await repository.availability(),
          BiometricAvailability.noHardware,
        );
        facade.canCheck = true;
        facade.enrolled = const [];
        expect(
          await repository.availability(),
          BiometricAvailability.notEnrolled,
        );
      },
    );

    test('a failed query never trusts the state', () async {
      facade.availabilityError = StateError('channel');
      expect(
        await repository.availability(),
        BiometricAvailability.queryFailed,
      );
    });
  });

  group('authenticate', () {
    test(
      'always challenges biometric-only with the localized reason',
      () async {
        final outcome = await repository.authenticate(
          localizedReason: 'Confirm to continue.',
        );
        expect(outcome, BiometricAuthOutcome.authenticated);
        expect(facade.lastReason, 'Confirm to continue.');
        expect(facade.lastBiometricOnly, isTrue);
      },
    );

    test('maps a negative result to the generic failure', () async {
      facade.authenticated = false;
      expect(
        await repository.authenticate(localizedReason: 'r'),
        BiometricAuthOutcome.failed,
      );
    });

    test('maps every known exception code to the domain outcome', () async {
      const cases = <LocalAuthExceptionCode, BiometricAuthOutcome>{
        LocalAuthExceptionCode.userCanceled: BiometricAuthOutcome.cancelled,
        LocalAuthExceptionCode.systemCanceled: BiometricAuthOutcome.cancelled,
        LocalAuthExceptionCode.timeout: BiometricAuthOutcome.cancelled,
        LocalAuthExceptionCode.temporaryLockout: BiometricAuthOutcome.lockedOut,
        LocalAuthExceptionCode.biometricLockout:
            BiometricAuthOutcome.permanentlyLockedOut,
        LocalAuthExceptionCode.noBiometricsEnrolled:
            BiometricAuthOutcome.notAvailable,
        LocalAuthExceptionCode.noBiometricHardware:
            BiometricAuthOutcome.notAvailable,
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
            BiometricAuthOutcome.notAvailable,
        LocalAuthExceptionCode.noCredentialsSet:
            BiometricAuthOutcome.notAvailable,
        LocalAuthExceptionCode.userRequestedFallback:
            BiometricAuthOutcome.failed,
        LocalAuthExceptionCode.authInProgress: BiometricAuthOutcome.failed,
        LocalAuthExceptionCode.uiUnavailable: BiometricAuthOutcome.failed,
        LocalAuthExceptionCode.deviceError: BiometricAuthOutcome.failed,
        LocalAuthExceptionCode.unknownError: BiometricAuthOutcome.failed,
      };
      for (final entry in cases.entries) {
        facade.authenticateError = LocalAuthException(code: entry.key);
        expect(
          await repository.authenticate(localizedReason: 'r'),
          entry.value,
          reason: entry.key.name,
        );
      }
    });

    test('unexpected errors fail closed as the generic failure', () async {
      facade.authenticateError = StateError('boom');
      expect(
        await repository.authenticate(localizedReason: 'r'),
        BiometricAuthOutcome.failed,
      );
    });
  });
}
