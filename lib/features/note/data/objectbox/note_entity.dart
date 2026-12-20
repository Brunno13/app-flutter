import 'package:objectbox/objectbox.dart';

/// ObjectBox entity of a persisted note.
///
/// Storage detail owned by the Data layer: the Domain never imports this
/// type and the presentation never sees it. Schema changes must go through
/// the versioned `objectbox-model.json`.
@Entity()
class NoteEntity {
  @Id()
  int id = 0;

  /// Null belongs exclusively to the offline demo, including legacy rows.
  String? owner;

  String title = '';
  String body = '';

  /// Stored and read back as UTC, matching the domain model contract.
  @Property(type: PropertyType.dateUtc)
  DateTime updatedAt = DateTime.fromMillisecondsSinceEpoch(0);

  NoteEntity({
    this.id = 0,
    this.title = '',
    this.body = '',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
}
