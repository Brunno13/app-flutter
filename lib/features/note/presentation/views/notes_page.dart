import 'package:app_flutter/features/note/domain/errors/notes_failure.dart';
import 'package:app_flutter/features/note/presentation/viewmodels/notes_view_model.dart';
import 'package:app_flutter/features/note/presentation/views/notes_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Owns exactly one subscription for the lifetime of this route.
class NotesPage extends StatefulWidget {
  const NotesPage({
    required this.createViewModel,
    this.paused = false,
    super.key,
  });

  final bool paused;
  final NotesViewModel Function() createViewModel;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  NotesViewModel? _model;

  @override
  void initState() {
    super.initState();
    if (!widget.paused) _open();
  }

  @override
  void didUpdateWidget(NotesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused == widget.paused) return;
    if (!widget.paused && _model == null) {
      _open();
    } else {
      _model?.setPaused(widget.paused);
    }
  }

  void _open() {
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
    final l10n = AppLocalizations.of(context)!;
    if (widget.paused) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.notesTitle)),
        body: Center(child: AppMessage(l10n.notesRenewing)),
      );
    }
    final model = _model;
    if (model == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.notesTitle)),
        body: Center(child: AppMessage(l10n.notesOpenFailed, error: true)),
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
