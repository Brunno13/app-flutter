import '../models/note.dart';

/// Persistence contract for notes.
///
/// Pure Dart: implementations live in the Data layer and must never leak
/// their storage entity, client or errors of the storage technology through
/// this contract.
abstract interface class NotesRepository {
  /// Emits the current notes and every subsequent change observed locally.
  ///
  /// Implementations back this with a storage watch, so writes made through
  /// any path are reflected to every listener.
  Stream<List<Note>> watchNotes();

  /// Adds a note with the given [title] and [body].
  ///
  /// Returns the stored note, including the generated [Note.id].
  Future<Note> addNote({required String title, required String body});

  /// Replaces the stored note that has the same [Note.id] as [note].
  /// Throws NotesFailure.notFound for invalid or deleted IDs.
  Future<void> updateNote(Note note);

  /// Removes the note with the given [id] when it exists.
  Future<void> deleteNote(int id);
}
