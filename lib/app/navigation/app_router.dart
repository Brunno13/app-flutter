import 'package:app_flutter/app/navigation/route_error_view.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// All private routes require an active session, including deep links.
GoRouter createAppRouter({
  required WidgetBuilder homeBuilder,
  required WidgetBuilder menuBuilder,
  required WidgetBuilder profileBuilder,
  required WidgetBuilder editProfileBuilder,
  required WidgetBuilder securityBuilder,
  WidgetBuilder? syncBuilder,
  required WidgetBuilder loginBuilder,
  WidgetBuilder? createAccountBuilder,
  WidgetBuilder? resetPasswordBuilder,
  Listenable? sessionRefresh,
  required bool Function() isAuthenticated,
}) {
  return GoRouter(
    initialLocation: HomeRoute.path,
    refreshListenable: sessionRefresh,
    redirect: (context, state) {
      final signedIn = isAuthenticated();
      final isPublicAuth = AuthRoute.publicPaths.contains(state.uri.path);
      if (!signedIn && !isPublicAuth) return AuthRoute.path;
      if (signedIn && isPublicAuth) return HomeRoute.path;
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: HomeRoute.path,
                name: HomeRoute.name,
                builder: (context, state) => homeBuilder(context),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: MenuRoute.path,
                name: MenuRoute.name,
                builder: (context, state) => menuBuilder(context),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: ProfileRoute.path,
                name: ProfileRoute.name,
                builder: (context, state) => profileBuilder(context),
              ),
            ],
          ),
        ],
        builder: (context, state, navigationShell) =>
            _AppShell(navigationShell: navigationShell),
      ),
      GoRoute(
        path: EditProfileRoute.path,
        name: EditProfileRoute.name,
        builder: (context, state) => editProfileBuilder(context),
      ),
      GoRoute(
        path: SecurityRoute.path,
        name: SecurityRoute.name,
        builder: (context, state) => securityBuilder(context),
      ),
      if (syncBuilder != null)
        GoRoute(
          path: SyncRoute.path,
          name: SyncRoute.name,
          builder: (context, state) => syncBuilder(context),
        ),
      GoRoute(
        path: AuthRoute.path,
        name: AuthRoute.name,
        builder: (context, state) => loginBuilder(context),
      ),
      if (createAccountBuilder != null)
        GoRoute(
          path: CreateAccountRoute.path,
          name: CreateAccountRoute.name,
          builder: (context, state) => createAccountBuilder(context),
        ),
      if (resetPasswordBuilder != null)
        GoRoute(
          path: ResetPasswordRoute.path,
          name: ResetPasswordRoute.name,
          builder: (context, state) => resetPasswordBuilder(context),
        ),
    ],
    errorBuilder: (context, state) =>
        const RouteErrorView(homePath: HomeRoute.path),
  );
}

/// Shell of the bottom navigation: the branch navigators keep their state
/// while the destination bar follows the selected branch.
class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DsBottomNavigation(
        selectedIndex: navigationShell.currentIndex,
        onSelected: navigationShell.goBranch,
        destinations: [
          DsNavDestination(
            iconBuilder: (color, size) =>
                DsNavHomeIcon(color: color, size: size),
            label: l10n.navHome,
          ),
          DsNavDestination(
            iconBuilder: (color, size) =>
                DsNavMenuIcon(color: color, size: size),
            label: l10n.navMenu,
          ),
          DsNavDestination(
            iconBuilder: (color, size) =>
                DsNavProfileIcon(color: color, size: size),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
