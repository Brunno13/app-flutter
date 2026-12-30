import 'package:objectbox/objectbox.dart';

/// Persisted last-sync timestamp per account and module in ObjectBox.
///
/// Contains non-sensitive metadata only (never credentials, tokens or raw
/// payloads). Scoped by `environment|baseUrl` and [userId], and cleared on
/// logout (even offline), account switch and `401 SESSION_REVOKED`.
@Entity()
class SyncStateEntity {
  SyncStateEntity({
    this.id = 0,
    required this.scope,
    required this.userId,
    required this.moduleId,
    required DateTime lastSyncedAt,
  }) : lastSyncedAt = lastSyncedAt.toUtc();

  @Id()
  int id;

  /// Isolates rows per environment and normalized API base URL.
  @Index()
  String scope;

  /// Server-side holder identifier (textual UUID).
  @Index()
  String userId;

  /// Stable module identifier (e.g. `app_config` or a feature slug).
  String moduleId;

  /// Instant of the last confirmed successful synchronization (UTC).
  @Property(type: PropertyType.dateUtc)
  DateTime lastSyncedAt;
}
