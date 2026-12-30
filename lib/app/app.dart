import 'dart:async';

import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/localization/app_locale.dart';
import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/sync/catalog_refresh_coordinator.dart';
import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/security.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:go_router/go_router.dart';

class App extends StatefulWidget {
  const App({
    required this.themeViewModel,
    this.session,
    this.appLanguage,
    this.createAuthViewModel,
    this.createProfileViewModel,
    this.createSecurityViewModel,
    this.createMenuViewModel,
    this.createHomeViewModel,
    this.catalogRefreshCoordinator,
    this.syncRepository,
    this.createSyncViewModel,
    this.installedVersion,
    this.homeWidgetRegistry,
    this.onOpenFeature,
    this.onOpenHomeWidget,
    this.onOpenStore,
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

  /// Application-scoped holder for the HTTP `Accept-Language` tag sent
  /// centrally by `DioHttpTransport`.
  final AppLanguage? appLanguage;

  /// Factory of the sign-in ViewModel; required together with [session].
  final AuthViewModel Function()? createAuthViewModel;

  /// Factory of the profile ViewModel; required together with [session].
  final ProfileViewModel Function()? createProfileViewModel;

  /// Factory of the security screen ViewModel. Optional: the security
  /// route falls back to an empty body when omitted, which only happens
  /// in isolated containers that never configure biometric unlock.
  final SecurityViewModel Function()? createSecurityViewModel;

  /// Optional factory of the session-scoped Menu ViewModel (`M2`).
  final MenuViewModel Function()? createMenuViewModel;

  /// Optional factory of the session-scoped Home ViewModel (`H1`).
  final HomeViewModel Function(VoidCallback onCatalogInvalidated)?
  createHomeViewModel;

  /// Optional unified Home + Menu manual refresh coordinator built by the
  /// composition root.
  final CatalogRefreshCoordinator? catalogRefreshCoordinator;

  /// Optional Synchronization Center coordinator (AFT-39).
  final SyncRepository? syncRepository;

  /// Optional factory of the route-scoped Synchronization Center ViewModel.
  final SyncViewModel Function()? createSyncViewModel;

  /// Installed semantic app version (`MAJOR.MINOR.PATCH`) used for
  /// `minAppVersion` enforcement on Menu and Home items.
  final AppVersion? installedVersion;

  /// Optional widget body renderer registry for Home (`H1`).
  final HomeWidgetRendererRegistry? homeWidgetRegistry;

  /// Optional handler invoked when tapping an available Menu item.
  final Future<void> Function(MenuItem item)? onOpenFeature;

  /// Optional handler invoked when tapping an available Home widget action.
  final Future<void> Function(HomeWidget widget)? onOpenHomeWidget;

  /// Optional callback invoked when the user accepts an app update dialog.
  final VoidCallback? onOpenStore;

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

  StreamSubscription<List<SyncModuleSnapshot>>? _syncModulesSub;
  StreamSubscription<int>? _pendingSyncSub;
  int _pendingSyncModulesCount = 0;
  bool _initialProfileSynced = false;
  bool _initialMenuSynced = false;
  bool _initialHomeSynced = false;
  bool _initialAppConfigRecorded = false;
  DateTime? _lastObservedAppConfigSync;
  DateTime? _selfRecordedAppConfigSync;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appLanguage?.update(
      apiLanguageForLocales(
        WidgetsBinding.instance.platformDispatcher.locales,
        AppLocalizations.supportedLocales,
      ),
    );
    _bindCatalogRefreshCoordinator(widget.catalogRefreshCoordinator);
    _bindSyncRepository();
    widget.biometricGate?.addListener(_onBiometricGateChanged);
    _onBiometricGateChanged();
    widget.session?.addListener(_syncAccount);
    if (widget.session?.session != null) _syncAccount();
    _setInitialSyncForeground();
  }

  @override
  void didUpdateWidget(covariant App oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.catalogRefreshCoordinator !=
        widget.catalogRefreshCoordinator) {
      _detachCatalogRefreshCoordinator(oldWidget.catalogRefreshCoordinator);
      _bindCatalogRefreshCoordinator(widget.catalogRefreshCoordinator);
    }
    if (oldWidget.syncRepository != widget.syncRepository) {
      oldWidget.syncRepository?.setForeground(false);
      _bindSyncRepository();
      _onBiometricGateChanged();
      _setInitialSyncForeground();
    }
    if (oldWidget.biometricGate != widget.biometricGate) {
      oldWidget.biometricGate?.removeListener(_onBiometricGateChanged);
      widget.biometricGate?.addListener(_onBiometricGateChanged);
      _onBiometricGateChanged();
    }
    if (oldWidget.session != widget.session) {
      oldWidget.session?.removeListener(_syncAccount);
      widget.session?.addListener(_syncAccount);
      _syncAccount();
    }
  }

  void _bindCatalogRefreshCoordinator(CatalogRefreshCoordinator? coordinator) {
    if (coordinator == null) return;
    coordinator.onHomeSucceeded = () {
      _homeViewModel?.notifyExternalRefreshSucceeded();
      _markAppConfigComponentSynced(home: true);
    };
    coordinator.onMenuSucceeded = () {
      _menuViewModel?.notifyExternalRefreshSucceeded();
      _markAppConfigComponentSynced(menu: true);
    };
  }

  void _detachCatalogRefreshCoordinator(
    CatalogRefreshCoordinator? coordinator,
  ) {
    if (coordinator == null) return;
    coordinator.onHomeSucceeded = null;
    coordinator.onMenuSucceeded = null;
  }

  static DateTime? _appConfigTimestamp(List<SyncModuleSnapshot> snapshots) {
    for (final snapshot in snapshots) {
      if (snapshot.id == appConfigSyncModuleId) return snapshot.lastSyncedAt;
    }
    return null;
  }

  void _bindSyncRepository() {
    unawaited(_syncModulesSub?.cancel());
    _syncModulesSub = null;
    unawaited(_pendingSyncSub?.cancel());
    _pendingSyncSub = null;
    final sync = widget.syncRepository;
    if (sync == null) {
      _pendingSyncModulesCount = 0;
      _lastObservedAppConfigSync = null;
      return;
    }
    final initial = sync.currentSnapshots;
    _pendingSyncModulesCount = sync.pendingModulesCount;
    _lastObservedAppConfigSync = _appConfigTimestamp(initial);
    _pendingSyncSub = sync.watchPendingModulesCount().listen((_) {
      if (!mounted || !identical(widget.syncRepository, sync)) return;
      final count = sync.pendingModulesCount;
      if (_pendingSyncModulesCount == count) return;
      setState(() => _pendingSyncModulesCount = count);
    });
    _syncModulesSub = sync.watchModules().listen((_) {
      if (!mounted || !identical(widget.syncRepository, sync)) return;
      final syncedAt = _appConfigTimestamp(sync.currentSnapshots);
      if (syncedAt != null && syncedAt != _lastObservedAppConfigSync) {
        _lastObservedAppConfigSync = syncedAt;
        if (syncedAt != _selfRecordedAppConfigSync) {
          _initialAppConfigRecorded = true;
          _profileViewModel?.confirmExternalSync();
          _homeViewModel?.notifyExternalRefreshSucceeded();
          _menuViewModel?.notifyExternalRefreshSucceeded();
        }
      }
    }, onError: (Object _) {});
  }

  void _onBiometricGateChanged() {
    widget.syncRepository?.setBiometricLocked(
      widget.biometricGate?.isLocked ?? false,
    );
  }

  void _setInitialSyncForeground() {
    final state = WidgetsBinding.instance.lifecycleState;
    widget.syncRepository?.setForeground(
      state == null ||
          state == AppLifecycleState.resumed ||
          state == AppLifecycleState.inactive,
    );
  }

  void _markAppConfigComponentSynced({
    bool profile = false,
    bool menu = false,
    bool home = false,
  }) {
    if (profile) _initialProfileSynced = true;
    if (menu) _initialMenuSynced = true;
    if (home) _initialHomeSynced = true;
    if (!_initialAppConfigRecorded &&
        _initialProfileSynced &&
        _initialMenuSynced &&
        _initialHomeSynced) {
      final syncedAt = DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch,
        isUtc: true,
      );
      _initialAppConfigRecorded =
          widget.syncRepository?.recordModuleSynced(
            appConfigSyncModuleId,
            syncedAt: syncedAt,
          ) ??
          false;
      if (_initialAppConfigRecorded) _selfRecordedAppConfigSync = syncedAt;
    }
  }

  String? _boundUserId;
  String? _boundSessionId;
  bool _wasInBackground = false;
  bool _refreshCatalogOnResume = false;

  /// Profile view-model shared by the profile and edit profile screens of
  /// the current session. Home also reads the confirmed avatar from it.
  ProfileViewModel? _profileViewModel;
  ProfileViewModel? _homeProfileModel;
  MenuViewModel? _menuViewModel;
  HomeViewModel? _homeViewModel;

  ProfileViewModel _sharedProfileViewModel() {
    final existing = _profileViewModel;
    if (existing != null) return existing;
    final created = widget.createProfileViewModel!();
    created.onServerSyncConfirmed = () =>
        _markAppConfigComponentSynced(profile: true);
    return _profileViewModel = created;
  }

  ProfileViewModel _profileForHome() {
    final profile = _sharedProfileViewModel();
    if (!identical(_homeProfileModel, profile)) {
      _homeProfileModel = profile;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_profileViewModel, profile)) {
          unawaited(profile.load());
        }
      });
    }
    return profile;
  }

  MenuViewModel _sharedMenuViewModel() =>
      _menuViewModel ??= widget.createMenuViewModel!();

  HomeViewModel _sharedHomeViewModel() =>
      _homeViewModel ??= widget.createHomeViewModel!(_onHomeCatalogInvalidated);

  void _onHomeCatalogInvalidated() {
    final menuModel = _menuViewModel;
    if (menuModel != null) {
      unawaited(menuModel.invalidateAndReload(discard: false));
    }
  }

  void _onMenuCatalogInvalidated() {
    final homeModel = _homeViewModel;
    if (homeModel != null) {
      unawaited(homeModel.invalidateAndReload(discard: false));
    }
  }

  void _syncAccount() {
    final session = widget.session?.session;
    widget.themeViewModel.bindAccount(session?.user.id);
    // The biometric gate protects an active session only: once the session
    // ends there is nothing left to lock and sign-in takes over.
    if (session == null) widget.biometricGate?.release();
    // Seed the display-name bridge at account boundaries only: a same-user
    // renewal must not overwrite a profile-confirmed name.
    if (session?.user.id != _boundUserId ||
        session?.sessionId != _boundSessionId) {
      _refreshCatalogOnResume = false;
      _initialProfileSynced = false;
      _initialMenuSynced = false;
      _initialHomeSynced = false;
      _selfRecordedAppConfigSync = null;
      final sync = widget.syncRepository;
      _lastObservedAppConfigSync = sync == null
          ? null
          : _appConfigTimestamp(sync.currentSnapshots);
      _initialAppConfigRecorded = _lastObservedAppConfigSync != null;
      widget.catalogRefreshCoordinator?.reset();
      _boundUserId = session?.user.id;
      _boundSessionId = session?.sessionId;
      _accountDisplayName.syncFrom(session?.user.name);
      // Session-scoped view-models belong to one account: release them at
      // every boundary so the next account starts without stale data and late
      // responses of in-flight operations are discarded.
      _profileViewModel?.dispose();
      _profileViewModel = null;
      _homeProfileModel = null;
      _menuViewModel?.reset();
      _menuViewModel?.dispose();
      _menuViewModel = null;
      _homeViewModel?.reset();
      _homeViewModel?.dispose();
      _homeViewModel = null;
    }
    _refreshCatalogIfReady();
  }

  void _invalidateCatalogs({bool pendingReload = false}) {
    _homeViewModel?.invalidate(pendingReload: pendingReload);
    _menuViewModel?.invalidate(pendingReload: pendingReload);
  }

  void _reloadCatalogs({bool invalidate = false}) {
    final home = _homeViewModel;
    final menu = _menuViewModel;
    if (invalidate) {
      if (home != null) unawaited(home.invalidateAndReload(discard: false));
      if (menu != null) unawaited(menu.invalidateAndReload(discard: false));
    } else {
      if (home != null) unawaited(home.load(forceRefresh: true));
      if (menu != null) unawaited(menu.load(forceRefresh: true));
    }
  }

  void _refreshCatalogIfReady() {
    if (!_refreshCatalogOnResume) return;
    final session = widget.session;
    if (session == null ||
        !session.isAuthenticated ||
        widget.biometricGate?.isLocked == true) {
      _refreshCatalogOnResume = false;
      return;
    }
    if (session.isRenewing) return;

    _refreshCatalogOnResume = false;
    _reloadCatalogs();
    final profile = _profileViewModel;
    if (profile != null && profile.failure != null) {
      unawaited(profile.load());
    }
  }

  void _openMenuTab() {
    final router = _router;
    if (router == null) return;
    router.go(MenuRoute.path);
  }

  void _openProfileTab() {
    final router = _router;
    if (router == null) return;
    router.go(ProfileRoute.path);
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

  void _openSync() {
    final router = _router;
    if (router == null) return;
    unawaited(router.push(SyncRoute.path));
  }

  Future<void> _handleOpenFeature(MenuItem item) async {
    final sync = widget.syncRepository;
    if (sync != null) {
      unawaited(sync.syncModuleIfPending(item.featureId, ignoreCooldown: true));
    }
    await widget.onOpenFeature!(item);
  }

  Future<void> _handleOpenHomeWidget(HomeWidget item) async {
    final sync = widget.syncRepository;
    if (sync != null) {
      unawaited(sync.syncModuleIfPending(item.featureId, ignoreCooldown: true));
    }
    await widget.onOpenHomeWidget!(item);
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
  void didChangeLocales(List<Locale>? locales) {
    final language = widget.appLanguage;
    if (language == null) return;
    final nextTag = apiLanguageForLocales(
      locales,
      AppLocalizations.supportedLocales,
    );
    if (!language.update(nextTag)) return;
    widget.catalogRefreshCoordinator?.reset();
    _initialMenuSynced = false;
    _initialHomeSynced = false;
    final session = widget.session;
    if (session == null || session.session == null) return;
    if (widget.biometricGate?.isLocked == true || !session.isAuthenticated) {
      _invalidateCatalogs();
      return;
    }
    if (_wasInBackground || session.isRenewing) {
      _invalidateCatalogs(pendingReload: true);
      _refreshCatalogOnResume = true;
      return;
    }
    _reloadCatalogs(invalidate: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _wasInBackground = true;
      _refreshCatalogOnResume = false;
      widget.syncRepository?.setForeground(false);
    } else if (state == AppLifecycleState.resumed) {
      if (_wasInBackground) _refreshCatalogOnResume = true;
      _wasInBackground = false;
      widget.syncRepository?.setForeground(true);
      // The session listener refreshes the catalog once the session is usable.
      widget.session?.revalidate();
    }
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
    unawaited(_syncModulesSub?.cancel());
    unawaited(_pendingSyncSub?.cancel());
    widget.syncRepository?.setForeground(false);
    _detachCatalogRefreshCoordinator(widget.catalogRefreshCoordinator);
    widget.biometricGate?.removeListener(_onBiometricGateChanged);
    widget.session?.removeListener(_syncAccount);
    WidgetsBinding.instance.removeObserver(this);
    _profileViewModel?.dispose();
    _menuViewModel?.dispose();
    _homeViewModel?.dispose();
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router ??= createAppRouter(
      homeBuilder: (_) => _withUser(
        (user) => ListenableBuilder(
          listenable: _accountDisplayName,
          builder: (_, _) {
            final name = _accountDisplayName.name ?? user.name;
            if (widget.createHomeViewModel == null) {
              return HomeView(
                userName: name,
                installedVersion: widget.installedVersion,
                onOpenProfile: _openProfileTab,
                onExploreMenu: _openMenuTab,
                onOpenStore: widget.onOpenStore,
              );
            }
            return Observer(
              builder: (_) {
                final profile = _profileForHome();
                return HomePage(
                  userName: profile.displayName ?? user.name,
                  viewModel: _sharedHomeViewModel(),
                  avatarBytes: profile.avatarBytes,
                  avatarRevision: profile.avatarRevision,
                  installedVersion: widget.installedVersion,
                  rendererRegistry: widget.homeWidgetRegistry,
                  onOpenWidget: widget.onOpenHomeWidget == null
                      ? null
                      : _handleOpenHomeWidget,
                  onCatalogInvalidated: _onHomeCatalogInvalidated,
                  onOpenProfile: _openProfileTab,
                  onExploreMenu: _openMenuTab,
                  refreshCatalogOnMount:
                      widget.syncRepository != null &&
                      !_initialAppConfigRecorded,
                  onOpenStore: widget.onOpenStore,
                );
              },
            );
          },
        ),
      ),
      menuBuilder: (_) => _withUser((_) {
        if (widget.createMenuViewModel == null) {
          return MenuView(
            catalog: null,
            filteredGroups: const [],
            isLoading: false,
            failure: null,
            searchQuery: '',
            installedVersion: widget.installedVersion,
            onSearchChanged: (_) {},
            onClearSearch: () {},
            onRetry: () {},
            onRefresh: () async {},
            onOpenStore: widget.onOpenStore,
          );
        }
        final model = _sharedMenuViewModel();
        return MenuPage(
          viewModel: model,
          refreshOnMount: !_initialMenuSynced || model.catalog == null,
          installedVersion: widget.installedVersion,
          onOpenFeature: widget.onOpenFeature == null
              ? null
              : _handleOpenFeature,
          onOpenStore: widget.onOpenStore,
          onCatalogInvalidated: _onMenuCatalogInvalidated,
        );
      }),
      profileBuilder: (_) => _withUser(
        (_) => Observer(
          builder: (_) => ProfilePage(
            viewModel: _sharedProfileViewModel(),
            themeMode: widget.themeViewModel.themeMode,
            onThemeChanged: (mode) => _selectTheme(context, mode),
            onSignOut: () => _handleSignOut(context),
            onEditProfile: _openEditProfile,
            onSecurity: _openSecurity,
            onSync: widget.createSyncViewModel == null ? null : _openSync,
            pendingSyncModulesCount: _pendingSyncModulesCount,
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
      syncBuilder: widget.createSyncViewModel == null
          ? null
          : (_) => _withUser(
              (_) => SyncPage(createViewModel: widget.createSyncViewModel!),
            ),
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
        localeListResolutionCallback: resolveSupportedLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        scaffoldMessengerKey: _messenger,
        routerConfig: router,
      ),
    );
  }
}
