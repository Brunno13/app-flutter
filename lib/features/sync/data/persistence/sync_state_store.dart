import 'package:app_flutter/features/sync/data/persistence/sync_state_entity.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/persistence/account_scope.dart';

/// ObjectBox store for non-sensitive per-module synchronization timestamps.
///
/// Scoped strictly by `sync:<environment>:<baseUrl>` and `userId`.
class SyncStateStore {
  SyncStateStore(
    Store store, {
    required String environment,
    required Uri baseUrl,
  }) : this.lazy(() => store, environment: environment, baseUrl: baseUrl);

  SyncStateStore.lazy(
    this._open, {
    required String environment,
    required Uri baseUrl,
  }) : _scope = 'sync:${accountScope(environment, baseUrl)}';

  final Store Function() _open;
  final String _scope;

  Store get _store => _open();
  Box<SyncStateEntity> get _box => _store.box<SyncStateEntity>();

  QueryBuilder<SyncStateEntity> _userQuery(String userId) => _box.query(
    SyncStateEntity_.scope.equals(_scope, caseSensitive: true) &
        SyncStateEntity_.userId.equals(userId, caseSensitive: true),
  );

  QueryBuilder<SyncStateEntity> _moduleQuery(String userId, String moduleId) =>
      _box.query(
        SyncStateEntity_.scope.equals(_scope, caseSensitive: true) &
            SyncStateEntity_.userId.equals(userId, caseSensitive: true) &
            SyncStateEntity_.moduleId.equals(moduleId, caseSensitive: true),
      );

  DateTime? loadLastSyncedAt(String userId, String moduleId) {
    final query = _moduleQuery(userId, moduleId).build();
    try {
      return query.findFirst()?.lastSyncedAt.toUtc();
    } finally {
      query.close();
    }
  }

  Map<String, DateTime> loadAllForUser(String userId) {
    final query = _userQuery(userId).build();
    try {
      return _rowsToMap(query.find());
    } finally {
      query.close();
    }
  }

  void saveLastSyncedAt(String userId, String moduleId, DateTime timestamp) {
    final utc = timestamp.toUtc();
    _store.runInTransaction(TxMode.write, () {
      _removeQuery(_moduleQuery(userId, moduleId));
      _box.put(
        SyncStateEntity(
          scope: _scope,
          userId: userId,
          moduleId: moduleId,
          lastSyncedAt: utc,
        ),
      );
    });
  }

  Stream<Map<String, DateTime>> watchForUser(String userId) {
    return _userQuery(userId)
        .watch(triggerImmediately: true)
        .map((query) => _rowsToMap(query.find()));
  }

  static Map<String, DateTime> _rowsToMap(List<SyncStateEntity> rows) {
    final result = <String, DateTime>{};
    for (final row in rows) {
      result[row.moduleId] = row.lastSyncedAt.toUtc();
    }
    return Map<String, DateTime>.unmodifiable(result);
  }

  void clearForUser(String userId) {
    _store.runInTransaction(
      TxMode.write,
      () => _removeQuery(_userQuery(userId)),
    );
  }

  void clear() {
    _store.runInTransaction(
      TxMode.write,
      () => _removeQuery(
        _box.query(SyncStateEntity_.scope.equals(_scope, caseSensitive: true)),
      ),
    );
  }

  void _removeQuery(QueryBuilder<SyncStateEntity> builder) {
    final query = builder.build();
    try {
      query.remove();
    } finally {
      query.close();
    }
  }
}
