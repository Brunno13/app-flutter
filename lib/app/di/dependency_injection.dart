import 'package:app_flutter/shared/data/network/feature_read_backoff.dart';

import 'dart:io';

import 'package:app_flutter/app/sync/catalog_refresh_coordinator.dart';
import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/theme/data/objectbox_theme_preferences.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_cache.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache.dart';
import 'package:app_flutter/features/home/data/repositories/home_call_credentials.dart';
import 'package:app_flutter/features/home/data/repositories/quarkus_home_repository.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache.dart';
import 'package:app_flutter/features/menu/data/repositories/menu_call_credentials.dart';
import 'package:app_flutter/features/menu/data/repositories/quarkus_menu_repository.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/note/data/objectbox/objectbox_notes_repository.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/features/profile/data/images/avatar_png_converter.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache.dart';
import 'package:app_flutter/features/profile/data/repositories/profile_call_credentials.dart';
import 'package:app_flutter/features/profile/data/repositories/quarkus_profile_repository.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_converter.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:app_flutter/features/profile/domain/services/profile_display_name_sink.dart';
import 'package:app_flutter/features/profile/presentation/images/plugin_avatar_image_picker.dart';
import 'package:app_flutter/features/security/data/persistence/objectbox_biometric_unlock_preferences.dart';
import 'package:app_flutter/features/security/data/repositories/local_auth_biometric_repository.dart';
import 'package:app_flutter/features/security/data/repositories/quarkus_security_account_repository.dart';
import 'package:app_flutter/features/security/data/repositories/security_call_credentials.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_auth_repository.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/features/sync/data/modules/app_config_sync_module.dart';
import 'package:app_flutter/features/sync/data/persistence/sync_state_store.dart';
import 'package:app_flutter/features/sync/data/repositories/default_sync_repository.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/network/connectivity_plus_adapter.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/data/network/http_server_reachability.dart';
import 'package:app_flutter/shared/data/security/flutter_secure_storage_adapter.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_connectivity.dart';
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'dependency_injection.config.dart';

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
  // Registered manually below: the store with its runtime directory and
  // close callback, the platform secure storage with its security options,
  // the secure storage port (tests inject an in-memory stand-in), the
  // transport with the configured endpoint and dispose callback, the
  // auth adapter with its persisted-record store and session-scoped notes
  // repository, and the profile adapter with its display cache and the
  // same-API credential bridge. The list covers the manually registered
  // types the generated factories depend on.
  ignoreUnregisteredTypes: [
    NotesRepository,
    FlutterSecureStorage,
    HttpTransport,
    AuthRepository,
    ProfileRepository,
    AvatarImagePicker,
    AvatarImageConverter,
    ProfileDisplayNameSink,
  ],
)
Future<void> configureDependencies(
  GetIt container, {
  required AppEnvironment environment,
  String? objectBoxDirectory,
  String? apiBaseUrl,
  String? userAgent,
  String? initialAcceptLanguage,
  SecureStorage? secureStorage,
  Directory? invalidationDirectory,
  NetworkConnectivity? connectivity,
  ApiReachability? reachability,
  List<SyncModule> extraSyncModules = const [],
}) async {
  container.registerSingleton<AppEnvironment>(environment);
  final appLanguage = AppLanguage(initialAcceptLanguage);
  container.registerSingleton<AppLanguage>(appLanguage);
  // Bootstrap can supply a local deployment URL when no define is present.
  final appConfig = apiBaseUrl != null
      ? AppConfig(environment: environment, apiBaseUrl: apiBaseUrl)
      : AppConfig.fromDefines(environment);
  container.registerSingleton<AppConfig>(appConfig);

  // ObjectBox store: opened lazily on first use from the platform directory
  // provided by the composition root (bootstrap) and closed on container
  // reset. Omitted in isolated containers that never touch persistence.
  if (objectBoxDirectory != null) {
    container.registerLazySingleton<Store>(() {
      try {
        return Store(getObjectBoxModel(), directory: objectBoxDirectory);
      } on ObjectBoxException {
        throw NotesFailure.storage;
      }
    }, dispose: (store) => store.close());
  }

  // Platform secure storage for secrets: Keystore-wrapped AES-GCM on Android
  // and Keychain on Apple platforms, pinned to first_unlock_this_device so
  // credentials require a device unlock after restart and never migrate.
  container.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(
      aOptions: AndroidOptions(),
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  );

  // Secure storage port: the composition root owns the platform instance
  // and its security options. Tests inject an in-memory stand-in because
  // host tests never reach the platform plugin channels.
  if (secureStorage != null) {
    container.registerSingleton<SecureStorage>(secureStorage);
  } else {
    container.registerLazySingleton<SecureStorage>(
      () => FlutterSecureStorageAdapter(container<FlutterSecureStorage>()),
    );
  }

  // Display-name bridge: the profile view-model announces confirmed names
  // through the port and the home screen listens to the same instance. One
  // instance serves both keys and lives with the application; it carries
  // display data only, never credentials or photos.
  final accountDisplayName = AccountDisplayName();
  container.registerSingleton<AccountDisplayName>(accountDisplayName);
  container.registerSingleton<ProfileDisplayNameSink>(accountDisplayName);

  // HTTP transport: registered only when an endpoint is configured, mirroring
  // the ObjectBox store above. Disposed with the container; nothing resolves
  // it until a feature consumes the port.
  final endpoint = appConfig.apiBaseUrl;
  final preferences = endpoint == null || objectBoxDirectory == null
      ? null
      : ObjectBoxThemePreferences(
          () => container<Store>(),
          environment: environment.name,
          baseUrl: endpoint,
        );
  container.registerLazySingleton<ThemeViewModel>(
    () => ThemeViewModel(preferences),
  );
  if (endpoint != null) {
    ApiReachability? activeReachability;
    QuarkusAuthRepository? activeAuth;
    DefaultSyncRepository? sync;
    CatalogRefreshCoordinator? catalogRefresh;

    container.registerLazySingleton<HttpTransport>(
      () => DioHttpTransport(
        baseUrl: endpoint,
        userAgent: userAgent,
        resolveAcceptLanguage: () => appLanguage.tag,
        // Resolved lazily at failure/request time to avoid circular
        // dependencies while keeping shared/ independent of app/ and
        // features/ (ARCH002).
        onSessionRevoked: (bearerToken) async {
          if (!container.isRegistered<AuthRepository>()) return;
          final auth = container<AuthRepository>();
          if (auth case final QuarkusAuthRepository concrete) {
            await concrete.handleSessionRevoked(bearerToken: bearerToken);
          }
        },
        onBeforeRequest: (request) async {
          final adapter = sync;
          if (adapter == null) return;
          await adapter.beforeRequest(request);
        },
        resolveAuthSnapshot: () {
          final auth = activeAuth;
          final session = auth?.currentSession;
          final token = auth?.sameApiAccessToken;
          if (auth == null || session == null || token == null) return null;
          return TransportAuthSnapshot(
            userId: session.user.id,
            sessionId: session.sessionId,
            accessToken: token,
          );
        },
        onServerReachable: () {
          activeReachability?.reportReachable();
        },
        onServerUnreachable: () {
          activeReachability?.reportUnreachable();
        },
      ),
      dispose: (transport) => transport.dispose(),
    );

    container.registerSingleton<NetworkConnectivity>(
      connectivity ?? ConnectivityPlusAdapter(),
    );
    if (reachability != null) {
      activeReachability = reachability;
      container.registerSingleton<ApiReachability>(
        reachability,
        dispose: (monitor) {
          monitor.dispose();
          if (identical(activeReachability, monitor)) {
            activeReachability = null;
          }
        },
      );
    } else {
      container.registerLazySingleton<ApiReachability>(
        () => activeReachability = HttpServerReachability.forTransport(
          container<HttpTransport>(),
          connectivity: container<NetworkConnectivity>(),
        ),
        dispose: (monitor) {
          monitor.dispose();
          if (identical(activeReachability, monitor)) {
            activeReachability = null;
          }
        },
      );
    }
    // Resolve the store on each cache operation so an initial open failure
    // does not permanently disable cleanup for the session.
    final cache = objectBoxDirectory == null
        ? null
        : LoginProfileCache.lazy(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );
    // Profile display cache: the same isolation and boundary semantics as
    // the login cache above; the composition root erases it on every
    // session boundary through the clearPreferences hook below.
    final profileCache = objectBoxDirectory == null
        ? null
        : ProfileCache.lazy(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );

    // Local SSOT caches for Menu (M2) and Home (H1) in ObjectBox, isolated per
    // environment, base URL, user UUID and language tag, erased on every
    // session boundary through clearPreferences below.
    final menuCache = objectBoxDirectory == null
        ? null
        : MenuCache.lazy(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );
    final homeFeedCache = objectBoxDirectory == null
        ? null
        : HomeFeedCache.lazy(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );
    final syncStateStore = objectBoxDirectory == null
        ? null
        : SyncStateStore.lazy(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );

    final featureReadBackoff = FeatureReadBackoff();
    QuarkusMenuRepository? menu;
    QuarkusHomeRepository? home;
    QuarkusProfileRepository? profile;

    // A persisted catalog can exist before its route or adapter is built.
    void clearMenu() {
      final adapter = menu;
      if (adapter == null) {
        menuCache?.clear();
      } else {
        adapter.clearSession();
      }
    }

    void clearHome() {
      final adapter = home;
      if (adapter == null) {
        homeFeedCache?.clear();
      } else {
        adapter.clearSession();
      }
    }

    void clearSync() {
      catalogRefresh?.reset();
      final adapter = sync;
      if (adapter == null) {
        syncStateStore?.clear();
      } else {
        adapter.clearSession();
      }
    }

    // Profile image services: the platform picker lives in presentation
    // and the converter in Data; both are injected into the factory-scoped
    // profile view-model.
    container.registerLazySingleton<AvatarImagePicker>(
      () => PluginAvatarImagePicker(),
    );
    container.registerLazySingleton<AvatarImageConverter>(
      () => AvatarPngConverter(),
    );

    // Biometric unlock (AFT-29): the local_auth adapter is registered for
    // every configured build; the preference store joins the ObjectBox-
    // backed stores above and the clearPreferences hook erases it with
    // them, so a new login starts disabled and every session boundary
    // clears the scope even when the remote revocation fails.
    final biometricPreferences = objectBoxDirectory == null
        ? null
        : ObjectBoxBiometricUnlockPreferences(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );
    container.registerLazySingleton<BiometricAuthRepository>(
      () => const LocalAuthBiometricRepository(),
    );
    container.registerLazySingleton<SecurityAccountRepository>(() {
      final auth = container<AuthRepository>();
      if (auth case final QuarkusAuthRepository concrete) {
        return QuarkusSecurityAccountRepository(
          container<HttpTransport>(),
          concrete,
          _SessionBridge(concrete),
        );
      }
      throw StateError('Auth adapter is not the Quarkus implementation.');
    });
    if (biometricPreferences != null) {
      container.registerLazySingleton<BiometricUnlockPreferences>(
        () => biometricPreferences,
      );
      // Route-scoped screen view-model: the account identity is captured
      // from the active session, which guards the private route.
      container.registerFactory<SecurityViewModel>(() {
        final auth = container<AuthRepository>();
        final session = auth.currentSession;
        if (session == null) {
          throw StateError('The security screen requires an active session.');
        }
        return SecurityViewModel(
          container<BiometricUnlockPreferences>(),
          container<BiometricAuthRepository>(),
          session.user.id,
          accountRepository: container<SecurityAccountRepository>(),
          onSessionRevoked: () => auth.logout(),
        );
      });
    }

    // Auth adapter: registered with the transport and the persisted-record
    // store for configured builds. The published session
    // contract of API Quarkus v1.2.0 backs sign-in, restoration, renewal
    // and revocation; the record lives in secure storage under one key per
    // environment and base URL.
    container.registerLazySingleton<AuthRepository>(
      () => activeAuth = QuarkusAuthRepository(
        container<HttpTransport>(),
        AuthSessionRecordStore(
          container<SecureStorage>(),
          environment: environment.name,
          baseUrl: endpoint,
          invalidationDirectory: invalidationDirectory,
        ),
        profileCache: cache,
        clearPreferences: () => _clearSessionData([
          featureReadBackoff.reset,
          if (preferences != null) preferences.clear,
          () => profile?.resetSession(),
          if (profileCache != null) profileCache.clear,
          if (biometricPreferences != null) biometricPreferences.clear,
          clearMenu,
          clearHome,
          clearSync,
        ]),
      ),
      dispose: (repository) {
        if (repository case final QuarkusAuthRepository concrete) {
          concrete.dispose();
          if (identical(activeAuth, concrete)) activeAuth = null;
        }
      },
    );

    // Profile adapter: the published profile contract of API Quarkus
    // v1.3.0. The Bearer credential and the holder identity are wired
    // through the composition root over the auth adapter, so the token
    // never travels through the repository contract and the transport
    // pins it to the same API.
    container.registerLazySingleton<ProfileRepository>(
      () {
        final auth = container<AuthRepository>();
        if (auth case final QuarkusAuthRepository concrete) {
          return profile = QuarkusProfileRepository(
            container<HttpTransport>(),
            concrete,
            _SessionBridge(concrete),
            cache: profileCache,
          );
        }
        throw StateError('Auth adapter is not the Quarkus implementation.');
      },
      dispose: (_) {
        profile?.dispose();
        profile = null;
      },
    );

    // Dynamic Menu (M2) and Home Widgets (H1) adapters backed by API
    // Quarkus v1.8.0 (AQK-28) with ObjectBox SSOT caches cleared on every
    // session boundary through clearPreferences above.
    container.registerLazySingleton<MenuRepository>(
      () {
        final auth = container<AuthRepository>();
        if (auth case final QuarkusAuthRepository concrete) {
          return menu = QuarkusMenuRepository(
            container<HttpTransport>(),
            concrete,
            _SessionBridge(concrete),
            backoff: featureReadBackoff,
            resolveAcceptLanguage: () => appLanguage.tag,
            cache: menuCache,
            invalidateRelated: clearHome,
          );
        }
        throw StateError('Auth adapter is not the Quarkus implementation.');
      },
      dispose: (_) {
        menu?.dispose();
        menu = null;
      },
    );
    container.registerLazySingleton<HomeRepository>(
      () {
        final auth = container<AuthRepository>();
        if (auth case final QuarkusAuthRepository concrete) {
          return home = QuarkusHomeRepository(
            container<HttpTransport>(),
            concrete,
            _SessionBridge(concrete),
            backoff: featureReadBackoff,
            resolveAcceptLanguage: () => appLanguage.tag,
            cache: homeFeedCache,
            invalidateRelated: clearMenu,
          );
        }
        throw StateError('Auth adapter is not the Quarkus implementation.');
      },
      dispose: (_) {
        home?.dispose();
        home = null;
      },
    );

    container.registerLazySingleton<CatalogRefreshCoordinator>(
      () => catalogRefresh = CatalogRefreshCoordinator(
        homeRepository: container<HomeRepository>(),
        menuRepository: container<MenuRepository>(),
      ),
      dispose: (coordinator) {
        coordinator.reset();
        catalogRefresh = null;
      },
    );

    // Offline-first Synchronization Center coordinator (AFT-39).
    container.registerLazySingleton<SyncRepository>(
      () {
        final auth = container<AuthRepository>();
        final monitor = container<ApiReachability>();
        final refresh = container<CatalogRefreshCoordinator>();
        return sync = DefaultSyncRepository(
          modules: [
            AppConfigSyncModule(
              profileRepository: container<ProfileRepository>(),
              refreshMenu: () => refresh.refreshOne(CatalogRefreshOrigin.menu),
              refreshHome: () => refresh.refreshOne(CatalogRefreshOrigin.home),
              isServerOffline: () => monitor.isOffline,
            ),
            ...extraSyncModules,
          ],
          currentSession: () {
            final session = auth.currentSession;
            final now = DateTime.now();
            if (session == null ||
                !session.isActiveAt(now) && !session.isRenewableAt(now)) {
              return null;
            }
            return SessionGeneration.capture(
              session.user.id,
              session.sessionId,
              activeAuth?.sameApiUserId,
            );
          },
          sessionChanges: auth.watchSession().map<void>((_) {}),
          initiallyForeground: false,
          stateStore: syncStateStore,
          reachability: monitor,
        );
      },
      dispose: (_) {
        sync?.dispose();
        sync = null;
      },
    );
  }

  if (endpoint == null) {
    container.registerLazySingleton<NotesRepository>(
      () => ObjectBoxNotesRepository(container<Store>()),
    );
  } else {
    // Capture one session per screen. A stale reference must never switch
    // to a new account, even when the same user signs back in. Sessions
    // remain usable offline while inside their renewal window.
    container.registerFactory<NotesRepository>(() {
      final auth = container<AuthRepository>();
      final session = auth.currentSession;
      final now = DateTime.now();
      if (session == null ||
          session.sessionId == null ||
          (!session.isActiveAt(now) && !session.isRenewableAt(now))) {
        throw NotesFailure.storage;
      }
      final base = endpoint.toString().replaceFirst(RegExp(r'/$'), '');
      return ObjectBoxNotesRepository.scoped(
        container<Store>(),
        '${environment.name}|$base|${session.user.id}',
        () {
          final current = auth.currentSession;
          final checkNow = DateTime.now();
          return current != null &&
              current.sessionId == session.sessionId &&
              current.user.id == session.user.id &&
              (current.isActiveAt(checkNow) || current.isRenewableAt(checkNow));
        },
      );
    });
  }

  container.init();
  await container.allReady();
}

/// Attempt every registered erasure, then propagate the first failure to the
/// logout result. User-authored notes have an independent retention policy.
void _clearSessionData(List<void Function()> actions) {
  Object? first;
  StackTrace? trace;
  for (final clear in actions) {
    try {
      clear();
    } on Object catch (error, stack) {
      first ??= error;
      trace ??= stack;
    }
  }
  if (first != null) Error.throwWithStackTrace(first, trace!);
}

/// Same-API credentials stay in Data and are resolved per request.
class _SessionBridge
    implements
        ProfileCallCredentials,
        SecurityCallCredentials,
        MenuCallCredentials,
        HomeCallCredentials {
  const _SessionBridge(this._auth);
  final QuarkusAuthRepository _auth;

  @override
  String? get accessToken => _auth.sameApiAccessToken;

  @override
  String? get userId => _auth.sameApiUserId;
}
