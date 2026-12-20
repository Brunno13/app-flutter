import 'dart:async';

import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/features/note/domain/repositories/notes_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:mobx/mobx.dart';

part 'notes_view_model.g.dart';

/// Screen ViewModel of the notes slice.
///
/// Factory-scoped with an explicit lifecycle: [dispose] cancels the storage
/// subscription and the instance must not be used afterwards. Holds UI state
/// only; never imports Data or ObjectBox.
@injectable
class NotesViewModel = NotesViewModelBase with _$NotesViewModel;

abstract class NotesViewModelBase with Store {
  NotesViewModelBase(this._repository) {
    _subscription = _repository.watchNotes().listen(
      _onNotesObserved,
      onError: _onReadFailure,
    );
  }

  final NotesRepository _repository;
  StreamSubscription<List<Note>>? _subscription;

  @observable
  List<Note> notes = const [];

  @observable
  bool readFailed = false;

  @observable
  bool writeFailed = false;

  @action
  void _onReadFailure(Object error) {
    readFailed = true;
  }

  /// Pause the current watch without disposing the screen or replaying edits.
  void setPaused(bool paused) {
    final subscription = _subscription;
    if (subscription == null || paused == subscription.isPaused) return;
    if (paused) {
      subscription.pause();
    } else {
      subscription.resume();
    }
  }

  Future<void> _write(Future<void> Function() command) async {
    try {
      if (_subscription?.isPaused != false) return;
      await command();
      if (_subscription != null) runInAction(() => writeFailed = false);
    } on NotesFailure {
      if (_subscription != null) runInAction(() => writeFailed = true);
    }
  }

  @action
  Future<void> addNote({required String title, required String body}) {
    return _write(() => _repository.addNote(title: title, body: body));
  }

  @action
  Future<void> deleteNote(int id) {
    return _write(() => _repository.deleteNote(id));
  }

  /// Cancels the storage subscription. The ViewModel must not be used after.
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }

  @action
  void _onNotesObserved(List<Note> observed) {
    readFailed = false;
    notes = observed;
  }
}
