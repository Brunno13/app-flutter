import 'package:objectbox/objectbox.dart';

/// ObjectBox entity caching the profile metadata of the signed-in holder.
///
/// Storage detail owned by the profile Data layer: the Domain never
/// imports this type and the presentation never sees it. Schema changes
/// must go through the versioned `objectbox-model.json`. Secrets never
/// enter this entity — the knowledge base forbids tokens and passwords in
/// ObjectBox, and the avatar metadata holds no photo bytes either.
@Entity()
class ProfileCacheEntity {
  @Id()
  int id = 0;

  /// Isolation scope: environment and normalized API base URL.
  String scope = '';

  /// Server-side identifier (textual UUID) of the cached holder.
  String userId = '';

  String name = '';
  String email = '';

  /// Whether the last confirmed read carried avatar metadata.
  bool hasAvatar = false;

  String avatarContentType = '';
  int avatarSizeBytes = 0;
  int avatarWidth = 0;
  int avatarHeight = 0;

  /// Server-side update instant of the cached photo, stored and read back
  /// as UTC; part of the photo cache invalidation key.
  @Property(type: PropertyType.dateUtc)
  DateTime avatarUpdatedAt = DateTime.fromMillisecondsSinceEpoch(0);

  ProfileCacheEntity({
    this.id = 0,
    this.scope = '',
    this.userId = '',
    this.name = '',
    this.email = '',
    this.hasAvatar = false,
    this.avatarContentType = '',
    this.avatarSizeBytes = 0,
    this.avatarWidth = 0,
    this.avatarHeight = 0,
    DateTime? avatarUpdatedAt,
  }) : avatarUpdatedAt =
           avatarUpdatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
}
