import 'dart:io';

import 'package:app_flutter/features/note/data/objectbox/objectbox_notes_repository.dart';
import 'package:app_flutter/features/note/presentation/viewmodels/notes_view_model.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_objectbox_library.dart';
import '../../helpers/wait_for.dart';

void main() {
  loadObjectBoxLibraryForTests();

  test('write propagates through watch, repository and view model', () async {
    // The full offline chain of the slice: ViewModel command -> repository
    // write -> ObjectBox storage -> query watch -> observable state, and the
    // delete command emptying it again.
    final storeDirectory = await Directory.systemTemp.createTemp(
      'vertical_slice_test',
    );
    addTearDown(() async => storeDirectory.delete(recursive: true));

    final store = Store(getObjectBoxModel(), directory: storeDirectory.path);
    addTearDown(store.close);

    final repository = ObjectBoxNotesRepository(store);
    final viewModel = NotesViewModel(repository);
    addTearDown(viewModel.dispose);

    expect(viewModel.notes, isEmpty);

    await viewModel.addNote(
      title: 'Vertical slice',
      body: 'write -> watch -> repository -> view model',
    );

    await waitFor(
      () => viewModel.notes.isNotEmpty,
      reason: 'the view model to observe the write',
    );

    expect(viewModel.notes, hasLength(1));
    final observed = viewModel.notes.single;
    expect(observed.title, 'Vertical slice');
    expect(observed.updatedAt.isUtc, isTrue);

    await viewModel.deleteNote(observed.id);
    await waitFor(
      () => viewModel.notes.isEmpty,
      reason: 'the view model to observe the delete',
    );
  });
}
