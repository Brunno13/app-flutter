import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';

/// Biometric confirmation port of the security feature.
///
/// The implementation lives in Data over the local_auth plugin. The contract
/// is pure Dart and every confirmation is a biometric-only challenge: the
/// device fallback (PIN, pattern or password) never satisfies it, as the
/// task requires for both enabling and disabling the unlock.
abstract interface class BiometricAuthRepository {
  /// Resolves the strict availability of biometric unlocking.
  Future<BiometricAvailability> availability();

  /// Runs one biometric-only confirmation and maps the platform result.
  ///
  /// [localizedReason] is the message the native prompt shows to the user.
  Future<BiometricAuthOutcome> authenticate({required String localizedReason});
}
