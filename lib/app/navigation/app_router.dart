import 'package:app_flutter/app/navigation/route_error_view.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Builds the application router from the public contracts of the features.
///
/// [homeBuilder] supplies the home screen widget so the composition root can
/// wire feature dependencies (theme state) without pulling them into this
/// module. Locations that match no public route surface an explicit error
/// page offering the home route; there is no silent fallback.
GoRouter createAppRouter({
  required WidgetBuilder homeBuilder,
  required WidgetBuilder notesBuilder,
}) {
  return GoRouter(
    initialLocation: HomeRoute.path,
    routes: [
      GoRoute(
        path: HomeRoute.path,
        name: HomeRoute.name,
        builder: (context, state) => homeBuilder(context),
      ),
      GoRoute(
        path: NotesRoute.path,
        name: NotesRoute.name,
        builder: (context, state) => notesBuilder(context),
      ),
    ],
    errorBuilder: (context, state) =>
        const RouteErrorView(homePath: HomeRoute.path),
  );
}
