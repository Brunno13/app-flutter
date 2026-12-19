import 'dart:io';

import 'package:app_flutter/features/note/data/objectbox/objectbox_notes_repository.dart';
import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/load_objectbox_library.dart';
import '../../../../helpers/wait_for.dart';

void main() {
  loadObjectBoxLibraryForTests();

  late Directory storeDirectory;
  late Store store;
  late ObjectBoxNotesRepository repository;

  setUp(() async {
    storeDirectory = await Directory.systemTemp.createTemp(
      'notes_repository_test',
    );
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);
    repository = ObjectBoxNotesRepository(store);
  });

  tearDown(() async {
    store.close();
    await storeDirectory.delete(recursive: true);
  });

  test('watch emits the current notes and every subsequent change', () async {
    final first = await repository.addNote(title: 'First', body: 'Body 1');
    final second = await repository.addNote(title: 'Second', body: 'Body 2');

    final events = <List<Note>>[];
    final subscription = repository.watchNotes().listen(events.add);
    addTearDown(subscription.cancel);

    // triggerImmediately: the current state arrives right away.
    await waitFor(() => events.isNotEmpty, reason: 'the first watch event');
    expect(events.single, hasLength(2));
    expect(
      events.single.map((note) => note.id),
      containsAll([first.id, second.id]),
    );

    await repository.deleteNote(first.id);
    await waitFor(() => events.length >= 2, reason: 'the delete event');
    expect(events[1].map((note) => note.id), [second.id]);

    await repository.addNote(title: 'Third', body: 'Body 3');
    await waitFor(() => events.length >= 3, reason: 'the insert event');
    expect(events[2], hasLength(2));

    // A cancelled subscription observes nothing more.
    await subscription.cancel();
    final countAfterCancel = events.length;
    await repository.addNote(title: 'Fourth', body: 'Body 4');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(events, hasLength(countAfterCancel));
  });

  test('data survives store close and reopen (offline recovery)', () async {
    final note = await repository.addNote(title: 'Persisted', body: 'Body');
    expect(note.title, 'Persisted');

    store.close();
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);
    repository = ObjectBoxNotesRepository(store);

    final events = <List<Note>>[];
    final subscription = repository.watchNotes().listen(events.add);
    addTearDown(subscription.cancel);

    await waitFor(() => events.isNotEmpty, reason: 'the recovery watch event');
    expect(events.single, [note]);
  });

  test('updateNote replaces content and ordering follows updatedAt', () async {
    final older = await repository.addNote(title: 'Older', body: 'b');
    final newer = await repository.addNote(title: 'Newer', body: 'b');

    await repository.updateNote(
      older.copyWith(
        title: 'Older updated',
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await repository.updateNote(
      newer.copyWith(
        title: 'Newer updated',
        updatedAt: DateTime.utc(2026, 1, 2),
      ),
    );

    final events = <List<Note>>[];
    final subscription = repository.watchNotes().listen(events.add);
    addTearDown(subscription.cancel);

    await waitFor(() => events.isNotEmpty, reason: 'the update watch event');
    // Descending by updatedAt: the most recently updated note comes first.
    expect(events.single.map((note) => note.title), [
      'Newer updated',
      'Older updated',
    ]);
    expect(events.single.first.id, newer.id);
    expect(events.single.last.id, older.id);
  });

  test('independent watchers observe the same changes', () async {
    final first = repository.watchNotes();
    final second = repository.watchNotes();

    final firstEvents = <List<Note>>[];
    final secondEvents = <List<Note>>[];
    final subscriptions = [
      first.listen(firstEvents.add),
      second.listen(secondEvents.add),
    ];
    addTearDown(() async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    });

    await waitFor(
      () => firstEvents.isNotEmpty && secondEvents.isNotEmpty,
      reason: 'the initial event on both watchers',
    );

    final added = await repository.addNote(title: 'Shared', body: 'b');
    await waitFor(
      () => firstEvents.length >= 2 && secondEvents.length >= 2,
      reason: 'the insert event on both watchers',
    );
    expect(firstEvents[1].single, added);
    expect(secondEvents[1].single, added);
  });

  test('an update cannot insert a note with an unassigned ID', () async {
    final draft = Note(
      id: 0,
      title: 'draft',
      body: '',
      updatedAt: DateTime.utc(2026),
    );
    await expectLater(
      repository.updateNote(draft),
      throwsA(NotesFailure.notFound),
    );
    expect(await repository.watchNotes().first, isEmpty);
  });

  test('a stale edit cannot recreate a deleted note', () async {
    final note = await repository.addNote(title: 'old', body: '');
    await repository.deleteNote(note.id);
    await expectLater(
      repository.updateNote(note.copyWith(title: 'edited')),
      throwsA(NotesFailure.notFound),
    );
    expect(await repository.watchNotes().first, isEmpty);
  });

  test('closed storage reports domain failures on reads and writes', () async {
    final note = await repository.addNote(title: 'old', body: '');
    store.close();
    await expectLater(
      repository.watchNotes(),
      emitsError(NotesFailure.storage),
    );
    await expectLater(
      repository.addNote(title: 'new', body: ''),
      throwsA(NotesFailure.storage),
    );
    await expectLater(
      repository.updateNote(note),
      throwsA(NotesFailure.storage),
    );
    await expectLater(
      repository.deleteNote(note.id),
      throwsA(NotesFailure.storage),
    );
  });
}
