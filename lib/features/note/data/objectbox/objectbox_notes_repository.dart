import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/data/objectbox/note_entity.dart';
import 'package:app_flutter/features/note/data/objectbox/note_mapper.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/features/note/domain/repositories/notes_repository.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:injectable/injectable.dart' show LazySingleton;

/// ObjectBox-backed [NotesRepository].
///
/// ObjectBox stays inside the Data layer: queries and the storage entity are
/// mapped to domain models before leaving this class. Reads are backed by a
/// storage watch, so writes made through any path are observed by every
/// listener. No secrets are ever stored here.
@LazySingleton(as: NotesRepository)
class ObjectBoxNotesRepository implements NotesRepository {
  ObjectBoxNotesRepository(this._store);

  final Store _store;

  Box<NoteEntity> get _box => _store.box<NoteEntity>();

  @override
  Stream<List<Note>> watchNotes() async* {
    try {
      yield* _box
          .query()
          .order(NoteEntity_.updatedAt, flags: Order.descending)
          .watch(triggerImmediately: true)
          .map(
            (query) =>
                query.find().map(NoteMapper.toDomain).toList(growable: false),
          )
          .handleError((Object error) => throw NotesFailure.storage);
    } on ObjectBoxException {
      throw NotesFailure.storage;
    } on StateError {
      throw NotesFailure.storage;
    }
  }

  T _write<T>(T Function() operation) {
    try {
      return operation();
    } on ObjectBoxException {
      throw NotesFailure.storage;
    } on StateError {
      throw NotesFailure.storage;
    }
  }

  @override
  Future<Note> addNote({required String title, required String body}) async {
    // Storage keeps millisecond precision; truncate so the returned note
    // matches exactly what the watch stream reports later.
    final now = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch,
    );
    final entity = NoteEntity(title: title, body: body, updatedAt: now.toUtc());
    entity.id = _write(() => _box.put(entity, mode: PutMode.insert));
    return NoteMapper.toDomain(entity);
  }

  @override
  Future<void> updateNote(Note note) async {
    if (note.id <= 0) throw NotesFailure.notFound;
    _write(
      () => _store.runInTransaction(TxMode.write, () {
        // Keep the existence check and update atomic with respect to deletes.
        if (!_box.contains(note.id)) throw NotesFailure.notFound;
        _box.put(NoteMapper.toEntity(note), mode: PutMode.update);
      }),
    );
  }

  @override
  Future<void> deleteNote(int id) async {
    if (id > 0) _write(() => _box.remove(id));
  }
}
