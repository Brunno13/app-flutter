import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:go_router/go_router.dart';

// A later exact match must not outrank an earlier regional variant.
Locale _resolveLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  for (final requested in preferred ?? const <Locale>[]) {
    for (final locale in supported) {
      if (locale.languageCode == requested.languageCode) return locale;
    }
  }
  return supported.first;
}

class App extends StatefulWidget {
  const App({
    required this.themeViewModel,
    this.session,
    this.createAuthViewModel,
    this.createProfileViewModel,
    this.accountDisplayName,
    super.key,
  }) : assert(
         (session == null) == (createAuthViewModel == null),
         'session and createAuthViewModel must be provided together',
       ),
       assert(
         (session == null) == (createProfileViewModel == null),
         'session and createProfileViewModel must be provided together',
       );

  final ThemeViewModel themeViewModel;

  /// Session bridge for routing; `null` while authentication is disabled.
  final SessionController? session;

  /// Factory of the sign-in ViewModel; required together with [session].
  final AuthViewModel Function()? createAuthViewModel;

  /// Factory of the profile ViewModel; required together with [session].
  final ProfileViewModel Function()? createProfileViewModel;

  /// Display-name bridge shared with the home screen; the composition root
  /// provides the registered instance. Falls back to an internal instance
  /// when omitted.
  final AccountDisplayName? accountDisplayName;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final AccountDisplayName _accountDisplayName =
      widget.accountDisplayName ?? AccountDisplayName();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.session?.addListener(_syncAccount);
    if (widget.session?.session != null) _syncAccount();
  }

  String? _boundUserId;

  void _syncAccount() {
    final session = widget.session?.session;
    widget.themeViewModel.bindAccount(session?.user.id);
    // Seed the display-name bridge at account boundaries only: a same-user
    // renewal must not overwrite a profile-confirmed name.
    if (session?.user.id != _boundUserId) {
      _boundUserId = session?.user.id;
      _accountDisplayName.syncFrom(session?.user.name);
    }
  }

  void _selectTheme(BuildContext context, ThemeMode mode) {
    if (!_isAuthenticated()) return;
    if (!widget.themeViewModel.setMode(mode)) {
      // Resolve through the messenger (above the router) so a locale
      // change or navigation cannot invalidate the lookup.
      final messengerContext = _messenger.currentContext ?? context;
      final l10n = AppLocalizations.of(messengerContext);
      if (l10n == null) return;
      _messenger.currentState?.showSnackBar(
        SnackBar(content: Text(l10n.themeSaveFailed)),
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

  Future<void> _handleSignOut(BuildContext context) async {
    final controller = widget.session;
    if (controller == null || controller.session == null) return;
    final outcome = await controller.signOut();
    if (!mounted) return;
    // The build context that raised the action unmounts on redirect to
    // sign-in, so resolve messages through the messenger above the router.
    final l10n = AppLocalizations.of(_messenger.currentContext ?? context);
    if (l10n == null) return;
    final warnings = <String>[
      if (outcome.remote == Revocation.unconfirmed)
        l10n.signOutRemoteUnconfirmed,
      if (!outcome.profileCleared) l10n.signOutProfileNotCleared,
      if (outcome.local == LocalCleanup.blocked) l10n.signOutLocalBlocked,
      if (outcome.local == LocalCleanup.failed) l10n.signOutLocalFailed,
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
      homeBuilder: (_) => _withUser(
        (user) => ListenableBuilder(
          listenable: _accountDisplayName,
          builder: (_, _) =>
              HomeView(userName: _accountDisplayName.name ?? user.name),
        ),
      ),
      profileBuilder: (_) => _withUser(
        (_) => Observer(
          builder: (_) => ProfilePage(
            createViewModel: widget.createProfileViewModel!,
            themeMode: widget.themeViewModel.themeMode,
            onThemeChanged: (mode) => _selectTheme(context, mode),
            onSignOut: () => _handleSignOut(context),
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
        // No locale is forced: the device preference list decides, with
        // English as the template fallback when nothing is supported.
        localeListResolutionCallback: _resolveLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        scaffoldMessengerKey: _messenger,
        routerConfig: router,
      ),
    );
  }
}
