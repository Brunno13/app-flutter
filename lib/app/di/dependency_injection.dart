import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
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
  // the transport with the configured endpoint and dispose callback, and
  // the auth adapter registered with the transport.
  ignoreUnregisteredTypes: [
    Store,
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
}) async {
  container.registerSingleton<AppEnvironment>(environment);
  // Tests provide the endpoint directly; production reads the defines.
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

  // HTTP transport: registered only when an endpoint is configured, mirroring
  // the ObjectBox store above. Disposed with the container; nothing resolves
  // it until a feature consumes the port.
  final endpoint = appConfig.apiBaseUrl;
  if (endpoint != null) {
    container.registerLazySingleton<HttpTransport>(
      () => DioHttpTransport(baseUrl: endpoint),
      dispose: (transport) => transport.dispose(),
    );
    // Auth adapter: registered with the transport so the offline demo never
    // resolves it. The published /auth/login contract backs sign-in;
    // refresh and server-side revocation arrive with the AQK-11 homologation.
    container.registerLazySingleton<AuthRepository>(
      () => QuarkusAuthRepository(container<HttpTransport>()),
      dispose: (repository) {
        if (repository case final QuarkusAuthRepository concrete) {
          concrete.dispose();
        }
      },
    );
  }

  container.init();
  await container.allReady();
}
