import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/features/note/presentation/viewmodels/notes_view_model.dart';
import 'package:app_flutter/features/note/presentation/views/notes_page.dart';
import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_notes_repository.dart';
import '../../../../helpers/localized_app.dart';

Note _note(int id) => Note(
  id: id,
  title: 'Note $id',
  body: 'Body $id',
  updatedAt: DateTime.utc(2026, 12, 19),
);

void main() {
  testWidgets('Observer rebuilds the view when the view model state changes', (
    tester,
  ) async {
    final repository = FakeNotesRepository();
    final viewModel = NotesViewModel(repository);
    await tester.pumpWidget(
      localizedApp(home: NotesPage(createViewModel: () => viewModel)),
    );
    expect(find.text('No notes yet'), findsOneWidget);

    // Storage emission -> observable state -> Observer rebuild.
    repository.emit([_note(1), _note(2)]);
    await tester.pumpAndSettle();

    expect(find.text('No notes yet'), findsNothing);
    expect(find.text('Note 1'), findsOneWidget);
    expect(find.text('Note 2'), findsOneWidget);

    // The FAB adds through the view model command.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(repository.added, hasLength(1));
    expect(find.text('Note 3'), findsOneWidget);

    // The delete button forwards the note id.
    await tester.tap(find.byType(IconButton).first);
    await tester.pumpAndSettle();

    expect(repository.deleted, [1]);
  });

  testWidgets('page handles failures, recovers and cancels its subscription', (
    tester,
  ) async {
    final repository = FakeNotesRepository();
    await tester.pumpWidget(
      localizedApp(
        home: NotesPage(createViewModel: () => NotesViewModel(repository)),
      ),
    );
    expect(repository.hasListener, isTrue);
    repository.failRead();
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    repository.emit([]);
    await tester.pumpAndSettle();
    repository.failWrites = true;
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsOneWidget);
    repository.failWrites = false;
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(repository.hasListener, isFalse);
  });

  testWidgets('a store opening failure leaves the page safe to dispose', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        home: NotesPage(createViewModel: () => throw NotesFailure.storage),
      ),
    );
    expect(find.textContaining('Could not open notes'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
