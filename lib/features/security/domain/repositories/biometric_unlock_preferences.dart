/// Persisted biometric unlock preference of the security feature.
///
/// Mirrors the theme preference contract: one row per account inside the
/// deployment scope, holding the choice only — never tokens, passwords or
/// biometric material. A new login and every session boundary clear the
/// scope, so a fresh sign-in always starts disabled.
abstract interface class BiometricUnlockPreferences {
  /// The preference of [userId], or null when never set or cleared.
  bool? read(String userId);

  /// Persists [enabled] for [userId], replacing any previous value.
  void write(String userId, bool enabled);

  /// Erases every preference of the deployment scope.
  void clear();
}
