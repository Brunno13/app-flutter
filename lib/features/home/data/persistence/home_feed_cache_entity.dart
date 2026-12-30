import 'package:objectbox/objectbox.dart';

/// Cached Home summary feed (`GET /app/home` and `GET /app/home/{featureId}`)
/// persisted in ObjectBox as the local single source of truth
/// (`API -> ObjectBox -> UI`).
///
/// Strictly scoped by `environment|baseUrl`, holder [userId] and active
/// [language] tag. Never stores secrets or tokens, and is erased on logout,
/// account change, `401 SESSION_REVOKED`, or explicit invalidation.
@Entity()
class HomeFeedCacheEntity {
  HomeFeedCacheEntity({
    this.id = 0,
    required this.scope,
    required this.userId,
    required this.language,
    required this.rawJson,
    DateTime? updatedAt,
  }) : updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  @Id()
  int id;

  /// Isolates rows per environment and normalized API base URL.
  @Index()
  String scope;

  /// Server-side holder identifier (textual UUID).
  @Index()
  String userId;

  /// Canonical `Accept-Language` tag (`en` or `pt-BR`) this feed belongs to.
  String language;

  /// Validated `GET /app/home` JSON payload.
  String rawJson;

  /// Local persistence timestamp, stored as UTC.
  @Property(type: PropertyType.date)
  DateTime updatedAt;
}
