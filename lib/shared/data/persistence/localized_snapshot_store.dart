import 'package:objectbox/objectbox.dart';

/// One normalized document per endpoint, account and language.
/// Features own their schema, allowed fields and decoder.
class LocalizedSnapshotStore<E extends Object, T extends Object> {
  LocalizedSnapshotStore(
    this._open, {
    required this.scope,
    required this.scopeKey,
    required this.userKey,
    required this.languageKey,
    required this.create,
    required this.readJson,
    required this.readId,
    required this.decode,
    required this.encode,
  });

  final Store Function() _open;
  final String scope;
  final QueryStringProperty<E> scopeKey;
  final QueryStringProperty<E> userKey;
  final QueryStringProperty<E> languageKey;
  final E Function(String scope, String user, String language, String json)
  create;
  final String Function(E row) readJson;
  final int Function(E row) readId;
  final T Function(String json) decode;
  final String Function(T value) encode;

  QueryBuilder<E> _query([String? user, String? language]) {
    Condition<E> filter = scopeKey.equals(scope, caseSensitive: true);
    if (user != null) {
      filter = filter & userKey.equals(user, caseSensitive: true);
    }
    if (language != null) {
      filter = filter & languageKey.equals(language, caseSensitive: true);
    }
    return _open().box<E>().query(filter);
  }

  T? _read(Query<E> query) {
    final row = query.findFirst();
    if (row == null) return null;
    try {
      return decode(readJson(row));
    } on Exception {
      // Delete only the unreadable version, never a concurrent replacement.
      _open().box<E>().remove(readId(row));
      return null;
    }
  }

  T? load(String userId, {required String language}) {
    final query = _query(userId, language).build();
    try {
      return _read(query);
    } finally {
      query.close();
    }
  }

  Stream<T?> watch(String userId, {required String language}) async* {
    yield* _query(userId, language).watch(triggerImmediately: true).map(_read);
  }

  /// Only encoded, explicitly allowed domain fields reach disk.
  T put(String userId, String language, T value) {
    final json = encode(value);
    final db = _open();
    return db.runInTransaction(TxMode.write, () {
      _remove(userId, language);
      db.box<E>().put(create(scope, userId, language, json));
      return load(userId, language: language) ??
          (throw StateError('Missing snapshot after write'));
    });
  }

  void save({
    required String userId,
    required String language,
    required String rawJson,
  }) {
    put(userId, language, decode(rawJson));
  }

  void clearForUser(String userId) => _remove(userId);
  void clear() => _remove();

  void _remove([String? user, String? language]) {
    final query = _query(user, language).build();
    try {
      query.remove();
    } finally {
      query.close();
    }
  }
}
