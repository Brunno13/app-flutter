/// Secure key/value storage for secrets such as API tokens.
///
/// Pure Dart: the platform implementation (Keychain on Apple platforms,
/// Keystore-wrapped storage on Android) lives in Data. Every value passing
/// through this contract is sensitive: never log it, never persist it in
/// ObjectBox or plain files, and never place it in URLs built by other
/// layers.
abstract interface class SecureStorage {
  /// Returns the value stored under [key], or `null` when absent.
  Future<String?> read(String key);

  /// Stores [value] under [key], replacing any previous value.
  Future<void> write(String key, String value);

  /// Removes the value stored under [key] when it exists.
  Future<void> delete(String key);
}
