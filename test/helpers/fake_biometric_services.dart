import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_auth_repository.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';

/// Scriptable [BiometricAuthRepository] for host tests: no platform
/// channels are ever reached.
class FakeBiometricAuthRepository implements BiometricAuthRepository {
  /// Outcome returned by the next [authenticate]; defaults to a success.
  BiometricAuthOutcome outcome = BiometricAuthOutcome.authenticated;

  /// Result returned by [availability]; defaults to a strict availability.
  BiometricAvailability availabilityResult = BiometricAvailability.available;

  /// Failure thrown by the next [authenticate]; cleared after use.
  Object? authenticateFailure;

  /// Localized reasons of the [authenticate] calls, in order.
  final reasons = <String>[];

  /// Number of [availability] calls.
  int availabilityCalls = 0;

  @override
  Future<BiometricAvailability> availability() async {
    availabilityCalls++;
    return availabilityResult;
  }

  @override
  Future<BiometricAuthOutcome> authenticate({
    required String localizedReason,
  }) async {
    reasons.add(localizedReason);
    final failure = authenticateFailure;
    if (failure != null) {
      authenticateFailure = null;
      throw failure;
    }
    return outcome;
  }
}

/// In-memory [BiometricUnlockPreferences] with scripted I/O failures.
class FakeBiometricUnlockPreferences implements BiometricUnlockPreferences {
  /// Stored values per account; the map itself is the persisted state.
  final values = <String, bool>{};

  /// Writes recorded as `userId:enabled`, in order.
  final writes = <String>[];

  /// When true, [read] throws like a closed store.
  bool readFails = false;

  /// When true, [write] throws like a closed store.
  bool writeFails = false;

  @override
  bool? read(String userId) {
    if (readFails) throw StateError('closed');
    return values[userId];
  }

  @override
  void write(String userId, bool enabled) {
    if (writeFails) throw StateError('closed');
    values[userId] = enabled;
    writes.add('$userId:$enabled');
  }

  @override
  void clear() {
    if (readFails) throw StateError('closed');
    values.clear();
  }
}
