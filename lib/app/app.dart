import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:go_router/go_router.dart';

class App extends StatefulWidget {
  const App({
    required this.themeViewModel,
    this.session,
    this.createAuthViewModel,
    super.key,
  }) : assert(
         (session == null) == (createAuthViewModel == null),
         'session and createAuthViewModel must be provided together',
       );

  final ThemeViewModel themeViewModel;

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
    widget.session?.addListener(_syncAccount);
    if (widget.session?.session != null) _syncAccount();
  }

  void _syncAccount() {
    widget.themeViewModel.bindAccount(widget.session?.session?.user.id);
  }

  void _selectTheme(ThemeMode mode) {
    if (!_isAuthenticated()) return;
    if (!widget.themeViewModel.setMode(mode)) {
      _messenger.currentState?.showSnackBar(
        const SnackBar(content: Text('Theme changed, but could not be saved.')),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.session?.revalidate();
  }

  GoRouter? _router;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  bool _isAuthenticated() => widget.session?.isAuthenticated ?? false;

  Widget _withUser(Widget Function(AuthUser user) build) {
    final controller = widget.session;
    if (controller == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) {
        final user = controller.session?.user;
        if (!controller.isAuthenticated || user == null) {
          return const SizedBox.shrink();
        }
        return build(user);
      },
    );
  }

  Future<void> _handleSignOut() async {
    final controller = widget.session;
    if (controller == null || controller.session == null) return;
    final outcome = await controller.signOut();
    if (!mounted) return;
    final warnings = <String>[
      if (outcome.remote == Revocation.unconfirmed)
        'Signed out locally; server revocation was not confirmed.',
      if (!outcome.profileCleared)
        'Could not erase the saved profile on this device.',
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
  }

  @override
  void dispose() {
    widget.session?.removeListener(_syncAccount);
    WidgetsBinding.instance.removeObserver(this);
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router ??= createAppRouter(
      homeBuilder: (_) => _withUser((user) => HomeView(userName: user.name)),
      profileBuilder: (_) => _withUser(
        (user) => Observer(
          builder: (_) => ProfileView(
            name: user.name,
            email: user.email,
            themeMode: widget.themeViewModel.themeMode,
            onThemeChanged: _selectTheme,
            onSignOut: _handleSignOut,
          ),
        ),
      ),
      loginBuilder: (_) {
        final factory = widget.createAuthViewModel;
        return factory == null
            ? const LoginView.unavailable()
            : LoginPage(createViewModel: factory);
      },
      sessionRefresh: widget.session,
      isAuthenticated: _isAuthenticated,
    );

    return Observer(
      builder: (_) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: widget.themeViewModel.themeMode,
        themeAnimationDuration: widget.session?.isAuthenticated == true
            ? kThemeAnimationDuration
            : Duration.zero,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.systemUi(Theme.of(context).colorScheme),
          child: child!,
        ),
        scaffoldMessengerKey: _messenger,
        routerConfig: router,
      ),
    );
  }
}
