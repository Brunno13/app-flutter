// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notes_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$NotesViewModel on NotesViewModelBase, Store {
  late final _$notesAtom = Atom(
    name: 'NotesViewModelBase.notes',
    context: context,
  );

  @override
  List<Note> get notes {
    _$notesAtom.reportRead();
    return super.notes;
  }

  @override
  set notes(List<Note> value) {
    _$notesAtom.reportWrite(value, super.notes, () {
      super.notes = value;
    });
  }

  late final _$readFailedAtom = Atom(
    name: 'NotesViewModelBase.readFailed',
    context: context,
  );

  @override
  bool get readFailed {
    _$readFailedAtom.reportRead();
    return super.readFailed;
  }

  @override
  set readFailed(bool value) {
    _$readFailedAtom.reportWrite(value, super.readFailed, () {
      super.readFailed = value;
    });
  }

  late final _$writeFailedAtom = Atom(
    name: 'NotesViewModelBase.writeFailed',
    context: context,
  );

  @override
  bool get writeFailed {
    _$writeFailedAtom.reportRead();
    return super.writeFailed;
  }

  @override
  set writeFailed(bool value) {
    _$writeFailedAtom.reportWrite(value, super.writeFailed, () {
      super.writeFailed = value;
    });
  }

  late final _$NotesViewModelBaseActionController = ActionController(
    name: 'NotesViewModelBase',
    context: context,
  );

  @override
  void _onReadFailure(Object error) {
    final _$actionInfo = _$NotesViewModelBaseActionController.startAction(
      name: 'NotesViewModelBase._onReadFailure',
    );
    try {
      return super._onReadFailure(error);
    } finally {
      _$NotesViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  Future<void> addNote({required String title, required String body}) {
    final _$actionInfo = _$NotesViewModelBaseActionController.startAction(
      name: 'NotesViewModelBase.addNote',
    );
    try {
      return super.addNote(title: title, body: body);
    } finally {
      _$NotesViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  Future<void> deleteNote(int id) {
    final _$actionInfo = _$NotesViewModelBaseActionController.startAction(
      name: 'NotesViewModelBase.deleteNote',
    );
    try {
      return super.deleteNote(id);
    } finally {
      _$NotesViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _onNotesObserved(List<Note> observed) {
    final _$actionInfo = _$NotesViewModelBaseActionController.startAction(
      name: 'NotesViewModelBase._onNotesObserved',
    );
    try {
      return super._onNotesObserved(observed);
    } finally {
      _$NotesViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
notes: ${notes},
readFailed: ${readFailed},
writeFailed: ${writeFailed}
    ''';
  }
}
