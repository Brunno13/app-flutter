import 'package:app_flutter/app/navigation/route_error_view.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// All private routes require an active session, including deep links.
GoRouter createAppRouter({
  required WidgetBuilder homeBuilder,
  required WidgetBuilder profileBuilder,
  required WidgetBuilder editProfileBuilder,
  required WidgetBuilder securityBuilder,
  required WidgetBuilder loginBuilder,
  Listenable? sessionRefresh,
  required bool Function() isAuthenticated,
}) {
  return GoRouter(
    initialLocation: HomeRoute.path,
    refreshListenable: sessionRefresh,
    redirect: (context, state) {
      final signedIn = isAuthenticated();
      final atLogin = state.uri.path == AuthRoute.path;
      if (!signedIn && !atLogin) return AuthRoute.path;
      if (signedIn && atLogin) return HomeRoute.path;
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
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(),
          NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: navigationShell.goBranch,
            destinations: [
              NavigationDestination(
                icon: const Icon(CupertinoIcons.house_fill),
                label: l10n.navHome,
              ),
              NavigationDestination(
                icon: const Icon(CupertinoIcons.person_fill),
                label: l10n.navProfile,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
