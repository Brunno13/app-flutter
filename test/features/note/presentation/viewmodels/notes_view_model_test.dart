import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/features/note/presentation/viewmodels/notes_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_notes_repository.dart';

Note _note(int id) => Note(
  id: id,
  title: 'Note $id',
  body: 'Body $id',
  updatedAt: DateTime.utc(2026, 12, 19),
);

void main() {
  test('starts empty and reflects repository emissions', () async {
    final repository = FakeNotesRepository();
    final viewModel = NotesViewModel(repository);
    addTearDown(viewModel.dispose);

    expect(viewModel.notes, isEmpty);

    repository.emit([_note(1), _note(2)]);
    await pumpEventQueue();

    expect(viewModel.notes, hasLength(2));
    expect(viewModel.notes.map((note) => note.id), [1, 2]);
  });

  test(
    'addNote command reaches the repository and updates the state',
    () async {
      final repository = FakeNotesRepository();
      final viewModel = NotesViewModel(repository);
      addTearDown(viewModel.dispose);

      await viewModel.addNote(title: 'First', body: 'Body');
      await pumpEventQueue();

      expect(repository.added, hasLength(1));
      expect(viewModel.notes.single.title, 'First');
    },
  );

  test('deleteNote command reaches the repository', () async {
    final repository = FakeNotesRepository();
    final viewModel = NotesViewModel(repository);
    addTearDown(viewModel.dispose);

    await viewModel.deleteNote(7);

    expect(repository.deleted, [7]);
  });

  test('dispose cancels the storage subscription', () async {
    final repository = FakeNotesRepository();
    final viewModel = NotesViewModel(repository);

    repository.emit([_note(1)]);
    await pumpEventQueue();
    expect(viewModel.notes, hasLength(1));

    viewModel.dispose();
    repository.emit([_note(1), _note(2)]);
    await pumpEventQueue();

    // The disposed ViewModel keeps the last observed state and ignores
    // everything that arrives after the cancellation.
    expect(viewModel.notes, hasLength(1));
  });
}
