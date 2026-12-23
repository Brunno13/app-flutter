import 'package:app_flutter/features/security/data/repositories/local_auth_facade.dart';
import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_auth_repository.dart';
import 'package:local_auth/local_auth.dart'
    show LocalAuthException, LocalAuthExceptionCode;

/// Data adapter of [BiometricAuthRepository] over the local_auth plugin.
///
/// Availability follows the strict rule of the task: hardware support, an
/// enabled biometric check and at least one enrolled biometric. Every
/// confirmation is biometric-only — the device fallback never satisfies the
/// challenge. Platform exception codes are mapped to the domain outcome;
/// unknown codes and unexpected errors fail closed as
/// [BiometricAuthOutcome.failed].
class LocalAuthBiometricRepository implements BiometricAuthRepository {
  const LocalAuthBiometricRepository({LocalAuthFacade? facade})
    : _facade = facade ?? const PluginLocalAuthFacade();

  final LocalAuthFacade _facade;

  @override
  Future<BiometricAvailability> availability() async {
    try {
      final supported = await _facade.isDeviceSupported();
      final canCheck = await _facade.canCheckBiometrics();
      if (!supported || !canCheck) return BiometricAvailability.noHardware;
      final enrolled = await _facade.getAvailableBiometrics();
      return enrolled.isEmpty
          ? BiometricAvailability.notEnrolled
          : BiometricAvailability.available;
    } on Object {
      return BiometricAvailability.queryFailed;
    }
  }

  @override
  Future<BiometricAuthOutcome> authenticate({
    required String localizedReason,
  }) async {
    try {
      final confirmed = await _facade.authenticate(
        localizedReason: localizedReason,
        biometricOnly: true,
      );
      return confirmed
          ? BiometricAuthOutcome.authenticated
          : BiometricAuthOutcome.failed;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout => BiometricAuthOutcome.cancelled,
        LocalAuthExceptionCode.temporaryLockout =>
          BiometricAuthOutcome.lockedOut,
        LocalAuthExceptionCode.biometricLockout =>
          BiometricAuthOutcome.permanentlyLockedOut,
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
        LocalAuthExceptionCode.noCredentialsSet =>
          BiometricAuthOutcome.notAvailable,
        _ => BiometricAuthOutcome.failed,
      };
    } on Object {
      return BiometricAuthOutcome.failed;
    }
  }
}
