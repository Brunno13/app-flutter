import 'dart:convert';
import 'dart:io';

import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';

/// Erasure failed but the independent block was written.
class RecordBlockedException implements Exception {}

/// Persists one coherent [AuthSessionRecord] per environment and base URL
/// in [SecureStorage].
///
/// One key keeps both tokens and their deadlines together. The storage
/// port offers no transaction between keys.
/// A corrupted record is discarded on load — device data is never trusted
/// without validation. Platform failures propagate; the repository decides
/// how to fail closed.
class AuthSessionRecordStore {
  AuthSessionRecordStore(
    this._storage, {
    required String environment,
    required Uri baseUrl,
    Directory? invalidationDirectory,
  }) : _directory = invalidationDirectory,
       _key = 'auth-session:$environment:${_normalize(baseUrl)}';

  final SecureStorage _storage;
  final String _key;

  static String _normalize(Uri baseUrl) {
    final text = baseUrl.toString();
    return text.endsWith('/') ? text.substring(0, text.length - 1) : text;
  }

  final Directory? _directory;
  Future<void> _tail = Future.value();

  // All operations share a queue, including cleanup after a cancelled
  // write. A failed operation must not poison the next one.
  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  // Independent, empty marker in app support. No session data ever enters
  // this directory. A broken Keychain/Keystore cannot undo a local logout.
  File? get _marker {
    final directory = _directory;
    if (directory == null) return null;
    final scope = utf8
        .encode(_key)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final parts = RegExp('.{1,120}')
        .allMatches(scope)
        .map((m) => m[0])
        .join('/');
    return File('${directory.path}/$parts/blocked');
  }

  Future<AuthSessionRecord?> load() => _serial(() async {
    final marker = _marker;
    if (marker != null && await marker.exists()) return null;
    final raw = await _storage.read(_key);
    if (raw == null || raw.isEmpty) return null;
    final record = AuthSessionRecord.tryDecode(raw);
    if (record == null) await _erase();
    return record;
  });

  Future<void> save(AuthSessionRecord record) => _serial(() async {
    await _storage.write(_key, record.encode());
    final marker = _marker;
    if (marker != null && await marker.exists()) await marker.delete();
  });

  Future<void> clear() => _serial(_erase);

  Future<void> _erase() async {
    final marker = _marker;
    var blocked = false;
    if (marker != null) {
      try {
        await marker.create(recursive: true);
        blocked = true;
      } on FileSystemException {
        // Still try to remove the actual credentials.
      }
    }
    try {
      await _storage.delete(_key);
    } on Object {
      // A failed delete may still allow overwriting the same key.
      try {
        await _storage.write(_key, '');
      } on Object {
        if (blocked) throw RecordBlockedException();
        rethrow;
      }
    }
  }
}
