import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'dependency_injection.config.dart';

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
  // Registered manually below with the runtime directory and close callback.
  ignoreUnregisteredTypes: [Store],
)
Future<void> configureDependencies(
  GetIt container, {
  required AppEnvironment environment,
  String? objectBoxDirectory,
}) async {
  container.registerSingleton<AppEnvironment>(environment);
  container.registerSingleton<AppConfig>(AppConfig.fromDefines(environment));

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

  container.init();
  await container.allReady();
}
