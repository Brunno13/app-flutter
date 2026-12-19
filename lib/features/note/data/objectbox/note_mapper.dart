import 'package:app_flutter/features/note/data/objectbox/note_entity.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';

/// Converts between the ObjectBox entity and the domain model.
///
/// This is the only place where both types meet: Domain and Presentation
/// only ever see [Note]; the storage entity never crosses this boundary.
class NoteMapper {
  const NoteMapper._();

  static Note toDomain(NoteEntity entity) {
    return Note(
      id: entity.id,
      title: entity.title,
      body: entity.body,
      updatedAt: entity.updatedAt.toUtc(),
    );
  }

  static NoteEntity toEntity(Note note) {
    return NoteEntity(
      id: note.id,
      title: note.title,
      body: note.body,
      updatedAt: note.updatedAt.toUtc(),
    );
  }
}
