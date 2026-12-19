/// Immutable domain model of a note.
///
/// Pure Dart: no Flutter, MobX, ObjectBox or persistence imports. The Data
/// layer maps its own entity onto this model; the rest of the app only ever
/// sees this type.
class Note {
  Note({
    required this.id,
    required this.title,
    required this.body,
    required DateTime updatedAt,
  }) : updatedAt = updatedAt.toUtc();

  /// Storage-generated identifier, stable for the life of the note.
  final int id;

  final String title;
  final String body;

  /// Last modification time, always normalized to UTC so equality and
  /// ordering never depend on the caller's timezone representation.
  final DateTime updatedAt;

  Note copyWith({String? title, String? body, DateTime? updatedAt}) {
    return Note(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Note &&
            other.id == id &&
            other.title == title &&
            other.body == body &&
            other.updatedAt == updatedAt);
  }

  @override
  int get hashCode => Object.hash(id, title, body, updatedAt);

  @override
  String toString() => 'Note(id: $id, title: $title, updatedAt: $updatedAt)';
}
