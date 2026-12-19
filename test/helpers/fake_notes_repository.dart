import 'dart:async';

import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/features/note/domain/repositories/notes_repository.dart';

/// In-memory [NotesRepository] that drives presentation tests
/// deterministically, without ObjectBox or the native library.
class FakeNotesRepository implements NotesRepository {
  final _controller = StreamController<List<Note>>();

  bool get hasListener => _controller.hasListener;
  bool failWrites = false;
  void failRead() => _controller.addError(NotesFailure.storage);

  /// Notes accepted by [addNote], in insertion order.
  final added = <Note>[];

  /// Ids passed to [deleteNote], in call order.
  final deleted = <int>[];

  /// Pushes [notes] as the new storage state to current watchers.
  void emit(List<Note> notes) => _controller.add(notes);

  @override
  Stream<List<Note>> watchNotes() => _controller.stream;

  @override
  Future<Note> addNote({required String title, required String body}) async {
    if (failWrites) throw NotesFailure.storage;
    final note = Note(
      id: added.length + 1,
      title: title,
      body: body,
      updatedAt: DateTime.utc(2026, 12, 19),
    );
    added.add(note);
    emit(List.of(added));
    return note;
  }

  @override
  Future<void> updateNote(Note note) async {
    final index = added.indexWhere((item) => item.id == note.id);
    if (index >= 0) {
      added[index] = note;
    } else {
      throw NotesFailure.notFound;
    }
    emit(List.of(added));
  }

  @override
  Future<void> deleteNote(int id) async {
    deleted.add(id);
    emit(added.where((note) => note.id != id).toList());
  }
}
