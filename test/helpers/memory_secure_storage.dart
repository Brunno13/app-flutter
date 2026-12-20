import 'package:app_flutter/shared/domain/security/secure_storage.dart';

/// In-memory [SecureStorage] stand-in for host tests.
///
/// Host tests never reach the Keychain/Keystore plugin channels, so the
/// fake keeps the suite offline and deterministic. The failure knobs
/// simulate an unavailable platform storage: [readError], [writeError] and
/// [deleteError] make the corresponding call throw while set.
class MemorySecureStorage implements SecureStorage {
  /// Stored values, keyed exactly as the production store keys them.
  final values = <String, String>{};

  /// When non-null, [read] throws it instead of reading.
  Object? readError;

  /// When non-null, [write] throws it instead of writing.
  Object? writeError;

  /// When non-null, [delete] throws it instead of deleting.
  Object? deleteError;

  @override
  Future<String?> read(String key) async {
    final error = readError;
    if (error != null) throw error;
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    final error = writeError;
    if (error != null) throw error;
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    final error = deleteError;
    if (error != null) throw error;
    values.remove(key);
  }
}
