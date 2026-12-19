import 'package:app_flutter/app/navigation/route_error_view.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Builds the application router from the public contracts of the features.
///
/// [homeBuilder] supplies the home screen widget so the composition root can
/// wire feature dependencies (theme state) without pulling them into this
/// module. When [isAuthenticated] is provided, routing follows the local
/// session: anonymous locations redirect to sign-in and an authenticated
/// visitor never stays on it; [sessionRefresh] re-evaluates the guard on
/// every session change. Without [isAuthenticated] the authentication
/// feature stays disabled, the login route is unreachable and deep links
/// recover to home. Locations that match no public route surface an
/// explicit error page; there is no silent fallback.
GoRouter createAppRouter({
  required WidgetBuilder homeBuilder,
  required WidgetBuilder notesBuilder,
  required WidgetBuilder loginBuilder,
  Listenable? sessionRefresh,
  bool Function()? isAuthenticated,
}) {
  return GoRouter(
    initialLocation: HomeRoute.path,
    refreshListenable: sessionRefresh,
    redirect: (context, state) {
      final authenticate = isAuthenticated;
      if (authenticate == null) {
        // Authentication disabled: keep the login route unreachable.
        return state.uri.path == AuthRoute.path ? HomeRoute.path : null;
      }
      final signedIn = authenticate();
      final atLogin = state.uri.path == AuthRoute.path;
      if (!signedIn && !atLogin) return AuthRoute.path;
      if (signedIn && atLogin) return HomeRoute.path;
      return null;
    },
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
      GoRoute(
        path: AuthRoute.path,
        name: AuthRoute.name,
        builder: (context, state) => loginBuilder(context),
      ),
    ],
    errorBuilder: (context, state) =>
        const RouteErrorView(homePath: HomeRoute.path),
  );
}
