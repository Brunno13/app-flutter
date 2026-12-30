import 'package:app_flutter/app/theme/data/theme_preference_entity.dart';
import 'package:app_flutter/app/theme/domain/theme_preferences.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/persistence/account_scope.dart';

/// Only one active account per deployment, as in the secure session store.
/// Synchronous transactions finish before logout or another login can run.
class ObjectBoxThemePreferences implements ThemePreferences {
  ObjectBoxThemePreferences(
    this._open, {
    required String environment,
    required Uri baseUrl,
  }) : _scope = accountScope(environment, baseUrl);

  final Store Function() _open;
  final String _scope;

  @override
  ThemeChoice? read(String userId) {
    final query = _open()
        .box<ThemePreferenceEntity>()
        .query(
          ThemePreferenceEntity_.scope.equals(_scope, caseSensitive: true) &
              ThemePreferenceEntity_.userId.equals(userId, caseSensitive: true),
        )
        .build();
    try {
      final name = query.findFirst()?.choice;
      return ThemeChoice.values.asNameMap()[name];
    } finally {
      query.close();
    }
  }

  @override
  void write(String userId, ThemeChoice choice) {
    final store = _open();
    final box = store.box<ThemePreferenceEntity>();
    store.runInTransaction(TxMode.write, () {
      _remove(box);
      box.put(
        ThemePreferenceEntity(
          scope: _scope,
          userId: userId,
          choice: choice.name,
        ),
      );
    });
  }

  @override
  void clear() => _remove(_open().box<ThemePreferenceEntity>());

  void _remove(Box<ThemePreferenceEntity> box) {
    final query = box
        .query(ThemePreferenceEntity_.scope.equals(_scope, caseSensitive: true))
        .build();
    try {
      query.remove();
    } finally {
      query.close();
    }
  }
}
