import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';

/// Stable identifier of the template's featured application settings module.
const String appConfigSyncModuleId = 'app_config';

/// Lifecycle status of a module inside the Synchronization Center.
enum SyncItemStatus { synced, pending, syncing, error }

/// Immutable UI/domain snapshot of one registered synchronization module.
///
/// Pure Dart: contains only non-sensitive metadata suitable for display.
class SyncModuleSnapshot {
  const SyncModuleSnapshot({
    required this.id,
    required this.featured,
    required this.iconSlug,
    required this.hasPendingChanges,
    required this.status,
    this.title,
    this.scope,
    this.lastSyncedAt,
    this.failure,
  });

  final String id;
  final bool featured;
  final String iconSlug;

  /// Optional display title supplied by feature modules. `null` falls back to
  /// the localized title of the featured app settings module in Presentation.
  final String? title;

  /// Optional scope summary line (e.g. "Menu, perfil e preferências").
  final String? scope;

  final bool hasPendingChanges;
  final SyncItemStatus status;

  /// Last successful sync instant in UTC, or `null` when never synced.
  final DateTime? lastSyncedAt;

  /// Latest isolated failure for this module, cleared on the next attempt.
  final SyncFailure? failure;
}

/// Outcome of syncing a single module.
class SyncModuleResult {
  const SyncModuleResult.success({required this.moduleId}) : failure = null;

  const SyncModuleResult.failure({
    required this.moduleId,
    required SyncFailure this.failure,
  });

  final String moduleId;
  final SyncFailure? failure;

  bool get succeeded => failure == null;
}

/// Aggregated outcome of a `Sync all` batch execution.
class SyncBatchResult {
  const SyncBatchResult({required this.results, this.abortedByPrimary = false});

  final List<SyncModuleResult> results;
  final bool abortedByPrimary;

  bool get allSucceeded =>
      !abortedByPrimary && results.every((result) => result.succeeded);

  bool get hasFailures =>
      abortedByPrimary || results.any((result) => !result.succeeded);
}
