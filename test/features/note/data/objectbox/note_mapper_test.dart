import 'package:app_flutter/features/note/data/objectbox/note_entity.dart';
import 'package:app_flutter/features/note/data/objectbox/note_mapper.dart';
import 'package:app_flutter/features/note/domain/models/note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NoteMapper', () {
    test('maps entity fields onto the domain model', () {
      final updatedAt = DateTime.utc(2026, 12, 19, 12);
      final entity = NoteEntity(
        id: 7,
        title: 'Title',
        body: 'Body',
        updatedAt: updatedAt,
      );

      final note = NoteMapper.toDomain(entity);

      expect(note.id, 7);
      expect(note.title, 'Title');
      expect(note.body, 'Body');
      expect(note.updatedAt, updatedAt);
      expect(note.updatedAt.isUtc, isTrue);
    });

    test('normalizes non-UTC instants to UTC in both directions', () {
      final instant = DateTime.fromMillisecondsSinceEpoch(1797638400123)
          .toLocal();

      final entity = NoteMapper.toEntity(
        Note(id: 1, title: 't', body: 'b', updatedAt: instant),
      );
      expect(entity.updatedAt.isUtc, isTrue);
      expect(
        entity.updatedAt.millisecondsSinceEpoch,
        instant.millisecondsSinceEpoch,
      );

      // Same instant, UTC representation (Dart DateTime equality is
      // representation-sensitive, so compare against the UTC form).
      expect(NoteMapper.toDomain(entity).updatedAt, instant.toUtc());
    });

    test('round-trips a domain model without loss', () {
      final note = Note(
        id: 42,
        title: 'Round trip',
        body: 'Body with umlauts: äöü ß',
        updatedAt: DateTime.utc(2026, 1, 2, 3, 4, 5, 678),
      );

      expect(NoteMapper.toDomain(NoteMapper.toEntity(note)), note);
    });
  });
}
