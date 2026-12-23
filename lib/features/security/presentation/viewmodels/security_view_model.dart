import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_auth_repository.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:mobx/mobx.dart';

part 'security_view_model.g.dart';

/// Transient guidance of the security screen, mapped to localized text by
/// the view: the biometric confirmation feedback plus persistence warnings.
enum SecurityFeedback {
  cancelled,
  failed,
  lockedOut,
  permanentlyLockedOut,
  notAvailable,
  readFailed,
  saveFailed,
}

/// Screen view-model of the security slice.
///
/// Route-scoped with an explicit lifecycle: [dispose] marks the instance
/// unusable and late responses of in-flight operations are discarded. The
/// account identity is captured once at construction because the screen is
/// only reachable with an active session. Holds UI state only and never
/// imports Data.
///
/// The switch is strict: it can only be used while the device biometrics
/// are available and the persisted preference could be read, and both
/// directions — enabling and disabling — require a real biometric
/// confirmation before the preference is written.
class SecurityViewModel = SecurityViewModelBase with _$SecurityViewModel;

abstract class SecurityViewModelBase with Store {
  SecurityViewModelBase(this._preferences, this._authenticator, this._userId);

  final BiometricUnlockPreferences _preferences;
  final BiometricAuthRepository _authenticator;
  final String _userId;
  bool _disposed = false;

  @observable
  bool isLoading = false;

  @observable
  bool isConfirming = false;

  @observable
  bool readFailed = false;

  /// Strict device capability; null before the first [load] completes.
  @observable
  BiometricAvailability? availability;

  /// The persisted preference of the account.
  @observable
  bool biometricEnabled = false;

  @observable
  SecurityFeedback? feedback;

  /// Whether the switch can be used: biometrics must be strictly available,
  /// the current preference must have been read, and no operation may be in
  /// flight.
  @computed
  bool get canToggle =>
      availability == BiometricAvailability.available && !readFailed && !isBusy;

  @computed
  bool get isBusy => isLoading || isConfirming;

  /// The switch position: a preference that outlived the biometrics renders
  /// off, because the screen can no longer manage it.
  @computed
  bool get switchIsOn =>
      biometricEnabled &&
      !readFailed &&
      availability == BiometricAvailability.available;

  @action
  Future<void> load() async {
    if (_disposed || isLoading) return;
    isLoading = true;
    feedback = null;
    try {
      var enabled = false;
      var failedToRead = false;
      try {
        enabled = _preferences.read(_userId) ?? false;
      } on Object {
        failedToRead = true;
      }
      final resolved = await _authenticator.availability();
      if (_disposed) return;
      runInAction(() {
        readFailed = failedToRead;
        biometricEnabled = enabled;
        availability = resolved;
        if (failedToRead) feedback = SecurityFeedback.readFailed;
      });
    } finally {
      if (!_disposed) runInAction(() => isLoading = false);
    }
  }

  /// Re-checks device biometric capability (e.g. after returning from OS
  /// settings) without clearing unrelated confirmation feedback unless the
  /// availability changed.
  @action
  Future<void> refreshAvailability() async {
    if (_disposed || isBusy) return;
    await _refreshAvailability();
  }

  @action
  Future<void> setBiometricEnabled(
    bool enabled, {
    required String localizedReason,
  }) async {
    if (_disposed || isBusy) return;
    if (readFailed || availability != BiometricAvailability.available) return;
    isConfirming = true;
    feedback = null;
    try {
      final outcome = await _confirm(localizedReason);
      if (_disposed) return;
      if (outcome == BiometricAuthOutcome.authenticated) {
        try {
          _preferences.write(_userId, enabled);
          runInAction(() => biometricEnabled = enabled);
        } on Object {
          // The confirmation succeeded but the choice could not be
          // persisted: warn instead of silently keeping the old value.
          runInAction(() => feedback = SecurityFeedback.saveFailed);
        }
      } else {
        runInAction(
          () => feedback = switch (outcome) {
            BiometricAuthOutcome.cancelled => SecurityFeedback.cancelled,
            BiometricAuthOutcome.lockedOut => SecurityFeedback.lockedOut,
            BiometricAuthOutcome.permanentlyLockedOut =>
              SecurityFeedback.permanentlyLockedOut,
            BiometricAuthOutcome.notAvailable => SecurityFeedback.notAvailable,
            _ => SecurityFeedback.failed,
          },
        );
        // Biometrics removed mid-flow: refresh the strict capability so
        // the switch turns off and disables with its guidance.
        if (outcome == BiometricAuthOutcome.notAvailable) {
          await _refreshAvailability();
        }
      }
    } finally {
      if (!_disposed) runInAction(() => isConfirming = false);
    }
  }

  Future<void> _refreshAvailability() async {
    try {
      final resolved = await _authenticator.availability();
      if (_disposed) return;
      runInAction(() => availability = resolved);
    } on Object {
      // The availability contract never throws; keep the current state.
    }
  }

  /// Runs the biometric confirmation, mapping an unexpected error to the
  /// generic failure so the switch never flips on an unconfirmed challenge.
  /// The adapter already maps every platform failure.
  Future<BiometricAuthOutcome> _confirm(String localizedReason) async {
    try {
      return await _authenticator.authenticate(
        localizedReason: localizedReason,
      );
    } on Object {
      return BiometricAuthOutcome.failed;
    }
  }

  void dispose() {
    _disposed = true;
  }
}
