/// Outcome of one biometric confirmation attempt. The Data adapter maps the
/// plugin result and its exception codes to these values so the domain and
/// presentation never see platform error shapes.
enum BiometricAuthOutcome {
  /// The biometric challenge was confirmed.
  authenticated,

  /// The user cancelled the prompt without a side effect.
  cancelled,

  /// The challenge failed for a reason other than cancellation or lockout.
  failed,

  /// The platform temporarily locked biometric use after repeated failures.
  lockedOut,

  /// The platform locked biometrics until unlocked in system settings or by
  /// device credentials; retrying immediately cannot succeed.
  permanentlyLockedOut,

  /// Biometrics are no longer available on this device.
  notAvailable,
}
