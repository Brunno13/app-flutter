import 'package:app_flutter/shared/domain/network/session_generation.dart';
import 'package:app_flutter/shared/domain/network/session_request_scope.dart';

/// An offline-first module registered in the Synchronization Center.
abstract interface class SyncModule {
  /// Stable, unique identifier matching the feature ID used by navigation.
  String get id;

  bool get featured;
  String get iconSlug;
  String? get title;
  String? get scope;

  /// Reads only the queue associated with the supplied account and session.
  bool hasPendingChanges(SessionGeneration session);

  /// Observes changes to the same queue for the lifetime of this subscription.
  Stream<bool> watchPendingChanges(SessionGeneration session);

  /// Flushes this session's queue and updates its ObjectBox data. Use
  /// [SessionRequestScope.checkCurrent] before starting work after an await
  /// and before acknowledging queue entries. The configured HTTP transport
  /// also validates the scope and cancels outstanding calls on session end.
  Future<void> sync(SessionRequestScope execution);
}
