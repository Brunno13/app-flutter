import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';

/// Notes list view of the offline slice.
///
/// Receives state and callbacks explicitly; the route wraps it in
/// an Observer when it consumes the notes ViewModel.
class NotesView extends StatelessWidget {
  const NotesView({
    required this.notes,
    this.readFailed = false,
    this.writeFailed = false,
    required this.onAddNote,
    required this.onDeleteNote,
    super.key,
  });

  final List<Note> notes;
  final bool readFailed;
  final bool writeFailed;

  /// Adds a note with the given title; body policy belongs to the caller.
  final ValueChanged<String> onAddNote;

  final ValueChanged<int> onDeleteNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notesTitle)),
      bottomNavigationBar: writeFailed
          ? SafeArea(child: AppMessage(l10n.notesSaveFailed, error: true))
          : null,
      body: readFailed
          ? Center(child: AppMessage(l10n.notesLoadFailed, error: true))
          : notes.isEmpty
          ? Center(child: AppMessage(l10n.notesEmpty))
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) {
                final note = notes[index];
                return ListTile(
                  title: Text(note.title),
                  subtitle: note.body.isEmpty ? null : Text(note.body),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l10n.notesDelete,
                    onPressed: () => onDeleteNote(note.id),
                  ),
                );
              },
            ),
      floatingActionButton: readFailed
          ? null
          : FloatingActionButton(
              tooltip: l10n.notesAdd,
              onPressed: () => onAddNote(l10n.notesNewTitle(notes.length + 1)),
              child: const Icon(Icons.add),
            ),
    );
  }
}
