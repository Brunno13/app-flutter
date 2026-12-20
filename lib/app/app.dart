import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:go_router/go_router.dart';

class App extends StatefulWidget {
  const App({
    required this.themeViewModel,
    required this.createNotesViewModel,
    this.session,
    this.createAuthViewModel,
    super.key,
  }) : assert(
         (session == null) == (createAuthViewModel == null),
         'session and createAuthViewModel must be provided together',
       );

  final ThemeViewModel themeViewModel;
  final NotesViewModel Function() createNotesViewModel;

  /// Session bridge for routing; `null` while authentication is disabled.
  final SessionController? session;

  /// Factory of the sign-in ViewModel; required together with [session].
  final AuthViewModel Function()? createAuthViewModel;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.session?.revalidate();
  }

  GoRouter? _router;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  bool _isAuthenticated() => widget.session?.isAuthenticated ?? false;

  Widget _buildHome(BuildContext context) {
    final session = widget.session;
    if (session == null) {
      return Observer(
        builder: (_) => HomeView(
          onOpenNotes: () => context.pushNamed(NotesRoute.name),
          isDarkMode: widget.themeViewModel.themeMode == ThemeMode.dark,
          onDarkModeChanged: widget.themeViewModel.setDarkMode,
        ),
      );
    }
    return ListenableBuilder(
      listenable: session,
      builder: (_, _) => Observer(
        builder: (_) => HomeView(
          onOpenNotes: session.isRenewing
              ? null
              : () {
                  if (!session.isRenewing) context.pushNamed(NotesRoute.name);
                },
          isDarkMode: widget.themeViewModel.themeMode == ThemeMode.dark,
          onDarkModeChanged: widget.themeViewModel.setDarkMode,
          signedInEmail: session.isAuthenticated
              ? session.session?.user.email
              : null,
          onSignOut: () async {
            final outcome = await session.signOut();
            // Home may already be gone when the network reply arrives.
            if (!mounted) return;
            final warnings = <String>[
              if (outcome.remote == Revocation.unconfirmed)
                'Signed out locally; server revocation was not confirmed.',
              if (outcome.local == LocalCleanup.blocked)
                'Saved credentials were blocked but could not be erased.',
              if (outcome.local == LocalCleanup.failed)
                'Could not remove or block saved credentials on this device.',
            ];
            if (warnings.isNotEmpty) {
              _messenger.currentState?.showSnackBar(
                SnackBar(content: Text(warnings.join(' '))),
              );
            }
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router ??= createAppRouter(
      homeBuilder: _buildHome,
      notesBuilder: (_) {
        final session = widget.session;
        if (session == null) {
          return NotesPage(createViewModel: widget.createNotesViewModel);
        }
        return ListenableBuilder(
          listenable: session,
          builder: (_, _) => NotesPage(
            createViewModel: widget.createNotesViewModel,
            paused: session.isRenewing || !session.isAuthenticated,
          ),
        );
      },
      loginBuilder: (_) {
        final createAuth = widget.createAuthViewModel;
        if (createAuth == null) {
          // Unreachable: the redirect recovers deep links to home while
          // authentication is disabled. Fail loudly if ever built.
          throw StateError('Login route built without an auth factory.');
        }
        return LoginPage(createViewModel: createAuth);
      },
      sessionRefresh: widget.session,
      isAuthenticated: widget.session == null ? null : _isAuthenticated,
    );

    return Observer(
      builder: (_) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: widget.themeViewModel.themeMode,
        scaffoldMessengerKey: _messenger,
        routerConfig: router,
      ),
    );
  }
}
