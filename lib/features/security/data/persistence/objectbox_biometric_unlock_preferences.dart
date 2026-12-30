import 'package:app_flutter/features/security/data/persistence/biometric_unlock_preference_entity.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/persistence/account_scope.dart';

/// ObjectBox persistence of the biometric unlock preference, mirroring the
/// theme preference store: one scope per deployment and base URL, one row
/// per account, and [clear] erases the scope on every session boundary.
///
/// Only one active account per deployment, as in the secure session store.
/// Synchronous transactions finish before logout or another login can run.
class ObjectBoxBiometricUnlockPreferences
    implements BiometricUnlockPreferences {
  ObjectBoxBiometricUnlockPreferences(
    this._open, {
    required String environment,
    required Uri baseUrl,
  }) : _scope = accountScope(environment, baseUrl);

  final Store Function() _open;
  final String _scope;

  @override
  bool? read(String userId) {
    final query = _open()
        .box<BiometricUnlockPreferenceEntity>()
        .query(
          BiometricUnlockPreferenceEntity_.scope.equals(
                _scope,
                caseSensitive: true,
              ) &
              BiometricUnlockPreferenceEntity_.userId.equals(
                userId,
                caseSensitive: true,
              ),
        )
        .build();
    try {
      return query.findFirst()?.enabled;
    } finally {
      query.close();
    }
  }

  @override
  void write(String userId, bool enabled) {
    final store = _open();
    final box = store.box<BiometricUnlockPreferenceEntity>();
    store.runInTransaction(TxMode.write, () {
      _remove(box);
      box.put(
        BiometricUnlockPreferenceEntity(
          scope: _scope,
          userId: userId,
          enabled: enabled,
        ),
      );
    });
  }

  @override
  void clear() => _remove(_open().box<BiometricUnlockPreferenceEntity>());

  void _remove(Box<BiometricUnlockPreferenceEntity> box) {
    final query = box
        .query(
          BiometricUnlockPreferenceEntity_.scope.equals(
            _scope,
            caseSensitive: true,
          ),
        )
        .build();
    try {
      query.remove();
    } finally {
      query.close();
    }
  }
}
