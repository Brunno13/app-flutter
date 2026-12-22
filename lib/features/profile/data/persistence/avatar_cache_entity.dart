import 'dart:typed_data';

import 'package:objectbox/objectbox.dart';

/// ObjectBox entity caching the bytes of the private avatar photo.
///
/// Storage detail owned by the profile Data layer. The bytes live apart
/// from the profile metadata row so a name change never rewrites the photo
/// blob. [sizeBytes] and [updatedAt] replicate the invalidation key of the
/// server metadata: the bytes are reused only while the confirmed metadata
/// still matches. Secrets never enter this entity, and the cached bytes
/// are discarded on every session boundary.
@Entity()
class AvatarCacheEntity {
  @Id()
  int id = 0;

  /// Isolation scope: environment and normalized API base URL.
  String scope = '';

  /// Server-side identifier (textual UUID) of the cached holder.
  String userId = '';

  Uint8List bytes = Uint8List(0);

  /// Exact size of the cached PNG, part of the invalidation key.
  int sizeBytes = 0;

  /// Server-side update instant of the cached photo, stored and read back
  /// as UTC; part of the photo cache invalidation key.
  @Property(type: PropertyType.dateUtc)
  DateTime updatedAt = DateTime.fromMillisecondsSinceEpoch(0);

  AvatarCacheEntity({
    this.id = 0,
    this.scope = '',
    this.userId = '',
    Uint8List? bytes,
    this.sizeBytes = 0,
    DateTime? updatedAt,
  }) : bytes = bytes ?? Uint8List(0),
       updatedAt = updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
}
