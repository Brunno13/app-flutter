import 'package:app_flutter/features/note/domain/models/note.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      bottomNavigationBar: writeFailed
          ? const SafeArea(
              child: AppMessage(
                'Could not save changes. Please try again.',
                error: true,
              ),
            )
          : null,
      body: readFailed
          ? const Center(
              child: AppMessage(
                'Could not load notes. Reopen Notes to retry.',
                error: true,
              ),
            )
          : notes.isEmpty
          ? const Center(child: AppMessage('No notes yet'))
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) {
                final note = notes[index];
                return ListTile(
                  title: Text(note.title),
                  subtitle: note.body.isEmpty ? null : Text(note.body),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => onDeleteNote(note.id),
                  ),
                );
              },
            ),
      floatingActionButton: readFailed
          ? null
          : FloatingActionButton(
              onPressed: () => onAddNote('Note ${notes.length + 1}'),
              child: const Icon(Icons.add),
            ),
    );
  }
}
