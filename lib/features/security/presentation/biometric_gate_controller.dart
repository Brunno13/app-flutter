import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_auth_repository.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:flutter/foundation.dart';

/// Feedback of one failed unlock attempt or preference read, mapped to
/// localized text by the lock view.
enum BiometricGateFeedback {
  cancelled,
  failed,
  lockedOut,
  permanentlyLockedOut,
  notAvailable,
  readFailed,
}

/// Cold-start gate of the biometric unlock.
///
/// Owned by the composition root: [start] evaluates once per process with
/// the restoration outcome, locking the private routes when a session was
/// restored and the account enabled the unlock — or when the preference
/// could not be read (fail closed). A failed attempt keeps the app locked
/// and offers a retry while the biometrics remain enrolled and are not
/// permanently locked; [release] lifts the gate when the session ends.
///
/// Background returns never re-challenge: the gate reacts to the session
/// lifecycle only, as delivered by AFT-29.
class BiometricGateController extends ChangeNotifier {
  BiometricGateController(
    this._preferences,
    this._authenticator,
    this._onSignOut,
  );

  final BiometricUnlockPreferences _preferences;
  final BiometricAuthRepository _authenticator;
  final Future<void> Function() _onSignOut;

  String? _userId;
  bool _started = false;
  bool _locked = false;
  bool _readFailed = false;
  bool _isUnlocking = false;
  bool _isSigningOut = false;
  bool _attempted = false;
  bool _canRetry = true;
  BiometricGateFeedback? _feedback;

  bool get isLocked => _locked;

  bool get isUnlocking => _isUnlocking;

  bool get isSigningOut => _isSigningOut;

  bool get readFailed => _readFailed;

  /// Whether a retry can be offered: no operation may be in flight and,
  /// unless recovering from a preference read failure, biometrics must still
  /// be enrolled and not permanently locked.
  bool get canRetry => _canRetry && !_isUnlocking && !_isSigningOut;

  BiometricGateFeedback? get feedback => _feedback;

  /// Evaluates the cold-start state exactly once. Locks for a restored
  /// session whose account enabled the unlock, or fail-closed if the
  /// preference cannot be read.
  void start({required bool sessionRestored, required String? userId}) {
    if (_started) return;
    _started = true;
    _userId = userId;
    if (!sessionRestored || userId == null) return;
    try {
      final enabled = _preferences.read(userId);
      if (enabled ?? false) {
        _locked = true;
        notifyListeners();
      }
    } on Object {
      // Fail closed: never bypass the biometric lock when storage fails.
      _readFailed = true;
      _locked = true;
      _feedback = BiometricGateFeedback.readFailed;
      _canRetry = true;
      notifyListeners();
    }
  }

  /// Runs the first attempt of the lock screen: only the first display
  /// challenges, later attempts come from the retry action. Does not
  /// launch a biometric prompt automatically while waiting on a read error.
  Future<void> unlockOnce({required String localizedReason}) async {
    if (!_locked || _attempted || _readFailed) return;
    _attempted = true;
    await unlock(localizedReason: localizedReason);
  }

  /// Runs one biometric-only confirmation (or re-reads the preference if
  /// the cold-start read failed). Success lifts the gate; any other outcome
  /// keeps it locked and refreshes retry eligibility.
  Future<void> unlock({required String localizedReason}) async {
    if (!_locked || _isUnlocking || _isSigningOut) return;
    _isUnlocking = true;
    _feedback = null;
    notifyListeners();
    try {
      if (_readFailed) {
        final userId = _userId;
        if (userId == null) {
          _feedback = BiometricGateFeedback.readFailed;
          _canRetry = false;
          return;
        }
        try {
          final enabled = _preferences.read(userId);
          _readFailed = false;
          if (!(enabled ?? false)) {
            _locked = false;
            _feedback = null;
            _canRetry = true;
            return;
          }
        } on Object {
          _feedback = BiometricGateFeedback.readFailed;
          _canRetry = true;
          return;
        }
      }
      final outcome = await _confirm(localizedReason);
      if (outcome == BiometricAuthOutcome.authenticated) {
        _locked = false;
        _feedback = null;
        _canRetry = true;
      } else {
        _feedback = switch (outcome) {
          BiometricAuthOutcome.cancelled => BiometricGateFeedback.cancelled,
          BiometricAuthOutcome.lockedOut => BiometricGateFeedback.lockedOut,
          BiometricAuthOutcome.permanentlyLockedOut =>
            BiometricGateFeedback.permanentlyLockedOut,
          BiometricAuthOutcome.notAvailable =>
            BiometricGateFeedback.notAvailable,
          _ => BiometricGateFeedback.failed,
        };
        _canRetry = outcome == BiometricAuthOutcome.permanentlyLockedOut
            ? false
            : await _biometricsStillAvailable();
      }
    } finally {
      _isUnlocking = false;
      notifyListeners();
    }
  }

  /// Ends the session and lifts the gate: nothing is left to protect.
  /// Guards against concurrent taps and lets the host supply its warning-
  /// aware sign-out callback.
  Future<void> signOut({Future<void> Function()? action}) async {
    if (_isSigningOut) return;
    _isSigningOut = true;
    notifyListeners();
    try {
      await (action ?? _onSignOut)();
    } finally {
      _isSigningOut = false;
      release();
    }
  }

  /// Lifts the gate without a challenge, used when the session ends.
  void release() {
    if (!_locked &&
        !_readFailed &&
        _feedback == null &&
        _attempted == false &&
        _canRetry) {
      return;
    }
    _locked = false;
    _readFailed = false;
    _feedback = null;
    _attempted = false;
    _canRetry = true;
    notifyListeners();
  }

  Future<bool> _biometricsStillAvailable() async {
    try {
      return await _authenticator.availability() ==
          BiometricAvailability.available;
    } on Object {
      return false;
    }
  }

  /// Runs the biometric confirmation, mapping an unexpected error to the
  /// generic failure so the app stays locked. The adapter already maps
  /// every platform failure.
  Future<BiometricAuthOutcome> _confirm(String localizedReason) async {
    try {
      return await _authenticator.authenticate(
        localizedReason: localizedReason,
      );
    } on Object {
      return BiometricAuthOutcome.failed;
    }
  }
}
