import 'dart:io';

import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/theme/data/objectbox_theme_preferences.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_cache.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/features/note/data/objectbox/objectbox_notes_repository.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/data/security/flutter_secure_storage_adapter.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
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
  // transport with the configured endpoint and dispose callback, and the
  // auth adapter with its persisted-record store and session-scoped notes
  // repository. The list covers the manually registered types the generated
  // factories depend on.
  ignoreUnregisteredTypes: [
    NotesRepository,
    FlutterSecureStorage,
    HttpTransport,
    AuthRepository,
  ],
)
Future<void> configureDependencies(
  GetIt container, {
  required AppEnvironment environment,
  String? objectBoxDirectory,
  String? apiBaseUrl,
  SecureStorage? secureStorage,
  Directory? invalidationDirectory,
}) async {
  container.registerSingleton<AppEnvironment>(environment);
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
    container.registerLazySingleton<HttpTransport>(
      () => DioHttpTransport(baseUrl: endpoint),
      dispose: (transport) => transport.dispose(),
    );
    // Resolve the store on each cache operation so an initial open failure
    // does not permanently disable cleanup for the session.
    final cache = objectBoxDirectory == null
        ? null
        : LoginProfileCache.lazy(
            () => container<Store>(),
            environment: environment.name,
            baseUrl: endpoint,
          );

    // Auth adapter: registered with the transport and the persisted-record
    // store for configured builds. The published session
    // contract of API Quarkus v1.2.0 backs sign-in, restoration, renewal
    // and revocation; the record lives in secure storage under one key per
    // environment and base URL.
    container.registerLazySingleton<AuthRepository>(
      () => QuarkusAuthRepository(
        container<HttpTransport>(),
        AuthSessionRecordStore(
          container<SecureStorage>(),
          environment: environment.name,
          baseUrl: endpoint,
          invalidationDirectory: invalidationDirectory,
        ),
        profileCache: cache,
        clearPreferences: preferences?.clear,
      ),
      dispose: (repository) {
        if (repository case final QuarkusAuthRepository concrete) {
          concrete.dispose();
        }
      },
    );
  }

  if (endpoint == null) {
    container.registerLazySingleton<NotesRepository>(
      () => ObjectBoxNotesRepository(container<Store>()),
    );
  } else {
    // Capture one session per screen. A stale reference must never switch
    // to a new account, even when the same user signs back in.
    container.registerFactory<NotesRepository>(() {
      final auth = container<AuthRepository>();
      final session = auth.currentSession;
      if (session == null ||
          session.sessionId == null ||
          !session.isActiveAt(DateTime.now())) {
        throw NotesFailure.storage;
      }
      final base = endpoint.toString().replaceFirst(RegExp(r'/$'), '');
      return ObjectBoxNotesRepository.scoped(
        container<Store>(),
        '${environment.name}|$base|${session.user.id}',
        () {
          final current = auth.currentSession;
          return current != null &&
              current.sessionId == session.sessionId &&
              current.user.id == session.user.id &&
              current.isActiveAt(DateTime.now());
        },
      );
    });
  }

  container.init();
  await container.allReady();
}
