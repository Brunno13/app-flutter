import 'dart:async';

import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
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
    this.createSecurityViewModel,
    this.biometricGate,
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

  /// Factory of the security screen ViewModel. Optional: the security
  /// route falls back to an empty body when omitted, which only happens
  /// in isolated containers that never configure biometric unlock.
  final SecurityViewModel Function()? createSecurityViewModel;

  /// Cold-start biometric gate; `null` while the feature is not
  /// configured. While locked it replaces the router content with the
  /// lock screen, blocking every private route.
  final BiometricGateController? biometricGate;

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

  /// Profile view-model shared by the profile and edit profile screens of
  /// the current account. Created lazily on first access so a session
  /// that never opens either screen resolves nothing, and released at
  /// account boundaries together with the display-name bridge.
  ProfileViewModel? _profileViewModel;

  ProfileViewModel _sharedProfileViewModel() =>
      _profileViewModel ??= widget.createProfileViewModel!();

  void _syncAccount() {
    final session = widget.session?.session;
    widget.themeViewModel.bindAccount(session?.user.id);
    // The biometric gate protects an active session only: once the session
    // ends there is nothing left to lock and sign-in takes over.
    if (session == null) widget.biometricGate?.release();
    // Seed the display-name bridge at account boundaries only: a same-user
    // renewal must not overwrite a profile-confirmed name.
    if (session?.user.id != _boundUserId) {
      _boundUserId = session?.user.id;
      _accountDisplayName.syncFrom(session?.user.name);
      // The profile view-model belongs to one account: release it at every
      // boundary so the next account starts without stale data and late
      // responses of in-flight operations are discarded.
      _profileViewModel?.dispose();
      _profileViewModel = null;
    }
  }

  void _openEditProfile() {
    final router = _router;
    if (router == null) return;
    unawaited(router.push(EditProfileRoute.path));
  }

  void _openSecurity() {
    final router = _router;
    if (router == null) return;
    unawaited(router.push(SecurityRoute.path));
  }

  void _openCreateAccount() {
    final router = _router;
    if (router == null) return;
    unawaited(router.push(CreateAccountRoute.path));
  }

  void _openResetPassword() {
    final router = _router;
    if (router == null) return;
    unawaited(router.push(ResetPasswordRoute.path));
  }

  void _returnToLogin() {
    final router = _router;
    if (router == null) return;
    router.go(AuthRoute.path);
  }

  void _selectTheme(BuildContext context, ThemeMode mode) {
    if (!_isAuthenticated()) return;
    if (!widget.themeViewModel.setMode(mode)) {
      // Resolve through the messenger (above the router) so a locale
      // change or navigation cannot invalidate the lookup.
      final messengerContext = _messenger.currentContext ?? context;
      final l10n = AppLocalizations.of(messengerContext);
      if (l10n == null) return;
      _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          buildDsSnackBar(
            messengerContext,
            message: l10n.themeSaveFailed,
            tone: DsSnackbarTone.warning,
          ),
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
    final messengerContext = _messenger.currentContext;
    if (messengerContext == null || !messengerContext.mounted) return;
    final l10n = AppLocalizations.of(messengerContext);
    if (l10n == null) return;
    final warnings = <String>[
      if (outcome.remote == Revocation.unconfirmed)
        l10n.signOutRemoteUnconfirmed,
      if (!outcome.profileCleared) l10n.signOutProfileNotCleared,
      if (outcome.local == LocalCleanup.blocked) l10n.signOutLocalBlocked,
      if (outcome.local == LocalCleanup.failed) l10n.signOutLocalFailed,
    ];
    if (warnings.isNotEmpty) {
      _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          buildDsSnackBar(
            messengerContext,
            message: warnings.join(' '),
            tone: DsSnackbarTone.warning,
          ),
        );
    }
  }

  @override
  void dispose() {
    widget.session?.removeListener(_syncAccount);
    WidgetsBinding.instance.removeObserver(this);
    _profileViewModel?.dispose();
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
            viewModel: _sharedProfileViewModel(),
            themeMode: widget.themeViewModel.themeMode,
            onThemeChanged: (mode) => _selectTheme(context, mode),
            onSignOut: () => _handleSignOut(context),
            onEditProfile: _openEditProfile,
            onSecurity: _openSecurity,
          ),
        ),
      ),
      editProfileBuilder: (_) => _withUser(
        (_) => EditProfilePage(viewModel: _sharedProfileViewModel()),
      ),
      securityBuilder: (_) {
        final factory = widget.createSecurityViewModel;
        return factory == null
            ? const SizedBox.shrink()
            : _withUser(
                (_) => SecurityPage(
                  createViewModel: factory,
                  onSessionRevoked: () => _handleSignOut(context),
                ),
              );
      },
      loginBuilder: (_) {
        final factory = widget.createAuthViewModel;
        return factory == null
            ? LoginView.unavailable(
                onForgotPassword: _openResetPassword,
                onSignUp: _openCreateAccount,
              )
            : LoginPage(
                createViewModel: factory,
                onForgotPassword: _openResetPassword,
                onSignUp: _openCreateAccount,
              );
      },
      createAccountBuilder: (_) => CreateAccountView(onSignIn: _returnToLogin),
      resetPasswordBuilder: (_) =>
          ResetPasswordView(onBackToLogin: _returnToLogin),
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
        builder: (context, child) {
          // The cold-start gate replaces the router content while locked:
          // no private route, deep link or navigation shell is reachable
          // until the biometric confirmation succeeds.
          final gate = widget.biometricGate;
          final routerChild = child!;
          Widget content = routerChild;
          if (gate != null) {
            content = ListenableBuilder(
              listenable: gate,
              builder: (_, _) => gate.isLocked
                  ? BiometricLockPage(
                      controller: gate,
                      onSignOut: () => _handleSignOut(context),
                    )
                  : routerChild,
            );
          }
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.systemUi(Theme.of(context).colorScheme),
            child: content,
          );
        },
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
