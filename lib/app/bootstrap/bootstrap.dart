import 'dart:io';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final environment = AppEnvironment.fromFlavor(appFlavor);
  final documentsDirectory = await getApplicationDocumentsDirectory();

  await configureDependencies(
    GetIt.instance,
    environment: environment,
    invalidationDirectory: Directory(
      p.join((await getApplicationSupportDirectory()).path, 'session-blocks'),
    ),
    objectBoxDirectory: p.join(documentsDirectory.path, 'objectbox'),
  );

  runApp(await prepareApp(GetIt.instance));
}

/// Resolve the initial session before creating the router or any private page.
Future<App> prepareApp(GetIt container) async {
  final themeViewModel = container<ThemeViewModel>();

  // Authentication is active only when the composition root registered the
  // auth adapter, which mirrors the configured endpoint. Without an
  // endpoint the app keeps its offline behavior and no session exists.
  SessionController? session;
  if (container.isRegistered<AuthRepository>()) {
    final repository = container<AuthRepository>();
    // Restore the persisted session before the first frame so the app
    // starts in its confirmed state: restored, sign-in required or
    // unconfirmed. The controller picks up whatever session the restore
    // published; the outcome needs no routing decision here.
    await repository.restore();
    session = SessionController(repository);
  }

  return App(
    themeViewModel: themeViewModel,
    createNotesViewModel: () => container<NotesViewModel>(),
    session: session,
    createAuthViewModel: session == null
        ? null
        : () => container<AuthViewModel>(),
  );
}
