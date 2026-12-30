import 'dart:async';
import 'dart:io';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/localization/app_locale.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/sync/catalog_refresh_coordinator.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/data/network/device_user_agent.dart';
import 'package:app_flutter/shared/data/platform/app_version_reader.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:flutter/services.dart'
    show AssetManifest, appFlavor, rootBundle;
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> bootstrap({
  List<SyncModule> syncModules = const [],
  Future<void> Function(MenuItem)? onOpenFeature,
  Future<void> Function(HomeWidget)? onOpenHomeWidget,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final environment = AppEnvironment.fromFlavor(appFlavor);
  final documentsDirectory = await getApplicationDocumentsDirectory();
  final userAgent = await DeviceUserAgent.resolve();
  final installedVersion = await DeviceAppVersion.resolve();
  final initialAcceptLanguage = apiLanguageForLocales(
    WidgetsBinding.instance.platformDispatcher.locales,
    AppLocalizations.supportedLocales,
  );

  await configureDependencies(
    GetIt.instance,
    environment: environment,
    apiBaseUrl: await localProductionEndpoint(environment),
    userAgent: userAgent,
    initialAcceptLanguage: initialAcceptLanguage,
    invalidationDirectory: Directory(
      p.join((await getApplicationSupportDirectory()).path, 'session-blocks'),
    ),
    objectBoxDirectory: p.join(documentsDirectory.path, 'objectbox'),
    extraSyncModules: syncModules,
  );

  runApp(
    await prepareApp(
      GetIt.instance,
      installedVersion: installedVersion,
      onOpenFeature: onOpenFeature,
      onOpenHomeWidget: onOpenHomeWidget,
    ),
  );
}

/// Explicit build definitions (including an empty value) take precedence.
/// A clone without a local deployment URL keeps sign-in unavailable.
Future<String?> localProductionEndpoint(AppEnvironment environment) async {
  if (environment != AppEnvironment.production ||
      const bool.hasEnvironment('API_BASE_URL')) {
    return null;
  }
  const path = 'assets/production/api-base-url.txt';
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  if (!manifest.listAssets().contains(path)) return null;
  return rootBundle.loadString(path);
}

/// Resolve the initial session before creating the router or any private page.
Future<App> prepareApp(
  GetIt container, {
  AppVersion? installedVersion,
  Future<void> Function(MenuItem)? onOpenFeature,
  Future<void> Function(HomeWidget)? onOpenHomeWidget,
}) async {
  final themeViewModel = container<ThemeViewModel>();

  // Without an endpoint only the unavailable sign-in form is reachable.
  SessionController? session;
  BiometricGateController? biometricGate;
  if (container.isRegistered<AuthRepository>()) {
    final repository = container<AuthRepository>();
    // Hydrate from local secure storage without blocking the first frame on
    // network I/O, then validate or renew against the server in the background.
    final outcome = await repository.restoreLocal();
    final hasLocalSession = outcome == RestoreOutcome.restored;
    if (hasLocalSession) {
      themeViewModel.bindAccount(
        repository.currentSession?.user.id,
        restored: true,
      );
    }
    if (hasLocalSession) {
      unawaited(repository.restore());
    }
    session = SessionController(repository);
    // Cold-start biometric gate: created only when the feature is fully
    // configured and evaluated once with the local restoration outcome, before
    // the first frame — protecting private routes even offline.
    if (container.isRegistered<BiometricAuthRepository>() &&
        container.isRegistered<BiometricUnlockPreferences>()) {
      biometricGate = BiometricGateController(
        container<BiometricUnlockPreferences>(),
        container<BiometricAuthRepository>(),
        () => session!.signOut(),
      );
      biometricGate.start(
        sessionRestored: hasLocalSession,
        userId: repository.currentSession?.user.id,
      );
    }
  }

  final catalogRefreshCoordinator =
      container.isRegistered<CatalogRefreshCoordinator>()
      ? container<CatalogRefreshCoordinator>()
      : null;
  final syncRepository = container.isRegistered<SyncRepository>()
      ? container<SyncRepository>()
      : null;
  syncRepository?.setBiometricLocked(biometricGate?.isLocked ?? false);

  return App(
    themeViewModel: themeViewModel,
    session: session,
    appLanguage: container.isRegistered<AppLanguage>()
        ? container<AppLanguage>()
        : null,
    accountDisplayName: container<AccountDisplayName>(),
    createAuthViewModel: session == null
        ? null
        : () => container<AuthViewModel>(),
    createProfileViewModel: session == null
        ? null
        : () => container<ProfileViewModel>(),
    createSecurityViewModel:
        session == null || !container.isRegistered<SecurityViewModel>()
        ? null
        : () => container<SecurityViewModel>(),
    createMenuViewModel:
        session == null || !container.isRegistered<MenuRepository>()
        ? null
        : () => MenuViewModel(
            container<MenuRepository>(),
            refreshCatalog: catalogRefreshCoordinator == null
                ? null
                : () => catalogRefreshCoordinator.refresh(
                    CatalogRefreshOrigin.menu,
                  ),
            refreshSingle: catalogRefreshCoordinator == null
                ? null
                : ({required restart}) => catalogRefreshCoordinator.refreshOne(
                    CatalogRefreshOrigin.menu,
                    restart: restart,
                  ),
          ),
    createHomeViewModel:
        session == null || !container.isRegistered<HomeRepository>()
        ? null
        : (onCatalogInvalidated) => HomeViewModel(
            container<HomeRepository>(),
            onCatalogInvalidated: onCatalogInvalidated,
            refreshCatalog: catalogRefreshCoordinator == null
                ? null
                : () => catalogRefreshCoordinator.refresh(
                    CatalogRefreshOrigin.home,
                  ),
            refreshSingle: catalogRefreshCoordinator == null
                ? null
                : ({required restart}) => catalogRefreshCoordinator.refreshOne(
                    CatalogRefreshOrigin.home,
                    restart: restart,
                  ),
          ),
    catalogRefreshCoordinator: catalogRefreshCoordinator,
    syncRepository: syncRepository,
    createSyncViewModel:
        session == null || !container.isRegistered<SyncRepository>()
        ? null
        : () => SyncViewModel(container<SyncRepository>()),
    installedVersion: installedVersion,
    onOpenFeature: onOpenFeature,
    onOpenHomeWidget: onOpenHomeWidget,
    biometricGate: biometricGate,
  );
}
