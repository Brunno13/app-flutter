import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/presentation/viewmodels/notes_view_model.dart';
import 'package:app_flutter/features/note/presentation/views/notes_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Owns exactly one subscription for the lifetime of this route.
class NotesPage extends StatefulWidget {
  const NotesPage({required this.createViewModel, super.key});

  final NotesViewModel Function() createViewModel;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  NotesViewModel? _model;

  @override
  void initState() {
    super.initState();
    try {
      _model = widget.createViewModel();
    } on NotesFailure {
      // The lazy store could not be opened. A new route retries initialization.
      _model = null;
    }
  }

  @override
  void dispose() {
    _model?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = _model;
    if (model == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notes')),
        body: const Center(
          child: Text('Could not open notes. Reopen Notes to retry.'),
        ),
      );
    }
    return Observer(
      builder: (_) => NotesView(
        notes: model.notes,
        readFailed: model.readFailed,
        writeFailed: model.writeFailed,
        onAddNote: (title) => model.addNote(title: title, body: ''),
        onDeleteNote: model.deleteNote,
      ),
    );
  }
}
