import 'dart:async';

import 'package:app_flutter/shared/domain/network/session_generation.dart';

import 'localized_snapshot_store.dart';

final class CatalogScope {
  const CatalogScope(this.generation, this.language);

  final SessionGeneration generation;
  String get userId => generation.userId;
  String? get sessionId => generation.sessionId;
  final String language;

  bool matches(CatalogScope? other) =>
      other != null &&
      generation.matches(other.generation) &&
      language == other.language;
}

/// ObjectBox owns all persisted reads. Memory is used exclusively by
/// configurations that do not provide a store.
final class CatalogSnapshots<T extends Object> {
  CatalogSnapshots(this._store);

  final LocalizedSnapshotStore<Object, T>? _store;
  final _changes = StreamController<void>.broadcast();
  CatalogScope? _memoryScope;
  T? _memory;
  int revision = 0;

  T? read(CatalogScope scope) {
    final store = _store;
    if (store == null) return scope.matches(_memoryScope) ? _memory : null;
    try {
      return store.load(scope.userId, language: scope.language);
    } on Object {
      return null;
    }
  }

  Stream<T?> watch(CatalogScope scope) async* {
    final store = _store;
    if (store != null) {
      yield* store.watch(scope.userId, language: scope.language);
      return;
    }
    // Subscribe before replaying so an intervening write cannot be missed.
    final events = StreamController<void>();
    final subscription = _changes.stream.listen(
      events.add,
      onDone: events.close,
    );
    try {
      events.add(null);
      yield* events.stream.map((_) => read(scope));
    } finally {
      await subscription.cancel();
      await events.close();
    }
  }

  T write(CatalogScope scope, T value) {
    final store = _store;
    if (store != null) return store.put(scope.userId, scope.language, value);
    _memoryScope = scope;
    _memory = value;
    _changes.add(null);
    return value;
  }

  void clear([String? userId]) {
    revision++;
    _memory = null;
    _memoryScope = null;
    final store = _store;
    if (store == null) {
      _changes.add(null);
    } else if (userId == null) {
      store.clear();
    } else {
      store.clearForUser(userId);
    }
  }

  void dispose() => _changes.close();
}
