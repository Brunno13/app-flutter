import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';
import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/features/sync/domain/repositories/sync_module.dart';
import 'package:app_flutter/shared/domain/network/session_generation.dart';
import 'package:app_flutter/shared/domain/network/session_request_scope.dart';

/// Featured built-in module representing general app configuration:
/// profile/avatar, dynamic menu and home summary widgets (`API -> ObjectBox`).
///
/// Always appears first in the Synchronization Center and executes first during
/// `Sync all`.
class AppConfigSyncModule implements SyncModule {
  AppConfigSyncModule({
    required this.profileRepository,
    required this.refreshMenu,
    required this.refreshHome,
    this.isServerOffline,
  });

  final ProfileRepository profileRepository;
  final Future<void> Function() refreshMenu;
  final Future<void> Function() refreshHome;

  /// Optional reachability predicate distinguishing real transport
  /// unavailability from HTTP `5xx` responses on Menu/Home endpoints.
  final bool Function()? isServerOffline;

  @override
  String get id => appConfigSyncModuleId;

  @override
  bool get featured => true;

  @override
  String get iconSlug => 'settings';

  @override
  String? get title => null;

  @override
  String? get scope => null;

  @override
  bool hasPendingChanges(SessionGeneration session) => false;

  @override
  Stream<bool> watchPendingChanges(SessionGeneration session) =>
      const Stream.empty();

  @override
  Future<void> sync(SessionRequestScope execution) async {
    final Profile profile;
    try {
      profile = await profileRepository.fetchProfile();
    } on ProfileFailure catch (failure) {
      throw _mapProfileFailure(failure);
    }

    execution.checkCurrent();
    if (profile.avatar != null) {
      try {
        await profileRepository.downloadAvatar();
      } on StorageUnavailableFailure {
        // S3 storage disabled/unavailable must not block profile, menu or home
        // synchronization (API Quarkus contract Part B).
      } on ProfileFailure catch (failure) {
        throw _mapProfileFailure(failure);
      }
    }

    execution.checkCurrent();
    final failures = <SyncFailure>[];
    Future<void> runMenu() async {
      try {
        await refreshMenu();
      } on MenuFailure catch (failure) {
        failures.add(_mapMenuFailure(failure));
      }
    }

    Future<void> runHome() async {
      try {
        await refreshHome();
      } on HomeFailure catch (failure) {
        failures.add(_mapHomeFailure(failure));
      }
    }

    await Future.wait([runMenu(), runHome()]);
    if (failures.isNotEmpty) {
      throw _selectPrimaryFailure(failures);
    }
  }

  static SyncFailure _selectPrimaryFailure(List<SyncFailure> failures) {
    for (final failure in failures) {
      if (failure is SyncUnauthorizedFailure) return failure;
    }
    for (final failure in failures) {
      if (failure is SyncOfflineFailure) return failure;
    }
    for (final failure in failures) {
      if (failure is SyncTimedOutFailure) return failure;
    }
    for (final failure in failures) {
      if (failure is SyncRateLimitedFailure) return failure;
    }
    return failures.first;
  }

  static SyncFailure _mapProfileFailure(ProfileFailure failure) {
    return switch (failure) {
      UnauthorizedFailure() => const SyncUnauthorizedFailure(),
      ConnectionFailedFailure() => const SyncOfflineFailure(),
      TimedOutFailure() => const SyncTimedOutFailure(),
      ConflictFailure() => const SyncConflictFailure(),
      ServiceUnavailableFailure() => const SyncServerFailure(),
      CancelledFailure() => const SyncCancelledFailure(),
      _ => const SyncUnexpectedFailure(),
    };
  }

  SyncFailure _mapMenuFailure(MenuFailure failure) {
    return switch (failure) {
      MenuUnauthorizedFailure() => const SyncUnauthorizedFailure(),
      MenuUnavailableFailure() =>
        isServerOffline?.call() == true
            ? const SyncOfflineFailure()
            : const SyncServerFailure(),
      MenuTimedOutFailure() => const SyncTimedOutFailure(),
      MenuRateLimitedFailure(retryAfter: final wait) => SyncRateLimitedFailure(
        retryAfter: wait,
      ),
      MenuCancelledFailure() => const SyncCancelledFailure(),
      _ => const SyncUnexpectedFailure(),
    };
  }

  SyncFailure _mapHomeFailure(HomeFailure failure) {
    return switch (failure) {
      HomeUnauthorizedFailure() => const SyncUnauthorizedFailure(),
      HomeUnavailableFailure() =>
        isServerOffline?.call() == true
            ? const SyncOfflineFailure()
            : const SyncServerFailure(),
      HomeTimedOutFailure() => const SyncTimedOutFailure(),
      HomeRateLimitedFailure(retryAfter: final wait) => SyncRateLimitedFailure(
        retryAfter: wait,
      ),
      HomeCancelledFailure() => const SyncCancelledFailure(),
      _ => const SyncUnexpectedFailure(),
    };
  }
}
