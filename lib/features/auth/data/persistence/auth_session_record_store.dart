import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';

/// Persists one coherent [AuthSessionRecord] per environment and base URL
/// in [SecureStorage].
///
/// The whole record lives under a single key so a read or a write is
/// atomic by construction: the port offers no transaction between keys.
/// A corrupted record is discarded on load — device data is never trusted
/// without validation. Platform failures propagate; the repository decides
/// how to fail closed.
class AuthSessionRecordStore {
  AuthSessionRecordStore(
    this._storage, {
    required String environment,
    required Uri baseUrl,
  }) : _key = 'auth-session:$environment:${_normalize(baseUrl)}';

  final SecureStorage _storage;
  final String _key;

  static String _normalize(Uri baseUrl) {
    final text = baseUrl.toString();
    return text.endsWith('/') ? text.substring(0, text.length - 1) : text;
  }

  /// The persisted record, or `null` when absent or corrupted; a corrupted
  /// value is deleted before returning `null`. Propagates platform read
  /// failures.
  Future<AuthSessionRecord?> load() async {
    final raw = await _storage.read(_key);
    if (raw == null) return null;
    final record = AuthSessionRecord.tryDecode(raw);
    if (record == null) {
      await _storage.delete(_key);
      return null;
    }
    return record;
  }

  /// Writes [record], replacing any previous value. Propagates platform
  /// write failures.
  Future<void> save(AuthSessionRecord record) =>
      _storage.write(_key, record.encode());

  /// Removes the record. Propagates platform delete failures.
  Future<void> clear() => _storage.delete(_key);
}
