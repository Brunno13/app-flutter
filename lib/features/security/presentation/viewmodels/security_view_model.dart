import 'dart:async';

import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/models/biometric_auth_outcome.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_auth_repository.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:mobx/mobx.dart';

part 'security_view_model.g.dart';

/// Transient guidance of the security screen, mapped to localized text by
/// the view: the biometric confirmation feedback plus persistence warnings.
enum SecurityFeedback {
  cancelled,
  failed,
  lockedOut,
  permanentlyLockedOut,
  notAvailable,
  readFailed,
  saveFailed,
}

/// Screen view-model of the security slice.
///
/// Route-scoped with an explicit lifecycle: [dispose] marks the instance
/// unusable and late responses of in-flight operations are discarded. The
/// account identity is captured once at construction because the screen is
/// only reachable with an active session. Holds UI state only and never
/// imports Data.
class SecurityViewModel = SecurityViewModelBase with _$SecurityViewModel;

abstract class SecurityViewModelBase with Store {
  SecurityViewModelBase(
    this._preferences,
    this._authenticator,
    this._userId, {
    this._accountRepository,
    this._onSessionRevoked,
  });

  final BiometricUnlockPreferences _preferences;
  final BiometricAuthRepository _authenticator;
  final SecurityAccountRepository? _accountRepository;
  final Future<void> Function()? _onSessionRevoked;
  Future<void> Function()? _sessionRevokedOverride;
  final String _userId;
  bool _disposed = false;
  int _sessionsLoadToken = 0;
  Timer? _passwordRateLimitTimer;

  static const Duration _maxRateLimitWait = Duration(seconds: 3600);

  /// Lets the hosting shell supply a sign-out handler that surfaces
  /// `LogoutOutcome` warnings while keeping the DI fallback intact.
  set sessionRevokedHandler(Future<void> Function()? handler) {
    _sessionRevokedOverride = handler;
  }

  bool get hasAccountActions => _accountRepository != null;

  @observable
  bool isLoading = false;

  @observable
  bool isConfirming = false;

  @observable
  bool readFailed = false;

  /// Strict device capability; null before the first [load] completes.
  @observable
  BiometricAvailability? availability;

  /// The persisted preference of the account.
  @observable
  bool biometricEnabled = false;

  @observable
  SecurityFeedback? feedback;

  @observable
  ObservableList<ActiveSession> sessions = ObservableList<ActiveSession>();

  @observable
  bool isLoadingSessions = false;

  @observable
  bool hasLoadedSessions = false;

  @observable
  bool isChangingPassword = false;

  @observable
  bool isPasswordRateLimited = false;

  @observable
  String? revokingSessionId;

  @observable
  bool isRevokingOthers = false;

  @observable
  SecurityFailure? sessionsFailure;

  @observable
  SecurityFailure? passwordFailure;

  /// Whether the switch can be used: biometrics must be strictly available,
  /// the current preference must have been read, and no operation may be in
  /// flight.
  @computed
  bool get canToggle =>
      availability == BiometricAvailability.available && !readFailed && !isBusy;

  @computed
  bool get isBusy => isLoading || isConfirming;

  @computed
  bool get hasOtherSessions => sessions.any((session) => !session.current);

  /// The switch position: a preference that outlived the biometrics renders
  /// off, because the screen can no longer manage it.
  @computed
  bool get switchIsOn =>
      biometricEnabled &&
      !readFailed &&
      availability == BiometricAvailability.available;

  @action
  Future<void> load() async {
    if (_disposed || isLoading) return;
    isLoading = true;
    feedback = null;
    try {
      var enabled = false;
      var failedToRead = false;
      try {
        enabled = _preferences.read(_userId) ?? false;
      } on Object {
        failedToRead = true;
      }
      final resolved = await _authenticator.availability();
      if (_disposed) return;
      runInAction(() {
        readFailed = failedToRead;
        biometricEnabled = enabled;
        availability = resolved;
        if (failedToRead) feedback = SecurityFeedback.readFailed;
      });
    } finally {
      if (!_disposed) runInAction(() => isLoading = false);
    }
  }

  /// Re-checks device biometric capability (e.g. after returning from OS
  /// settings).
  @action
  Future<void> refreshAvailability() async {
    if (_disposed || isBusy) return;
    await _refreshAvailability();
  }

  @action
  Future<void> setBiometricEnabled(
    bool enabled, {
    required String localizedReason,
  }) async {
    if (_disposed || isBusy) return;
    if (readFailed || availability != BiometricAvailability.available) return;
    isConfirming = true;
    feedback = null;
    try {
      final outcome = await _confirm(localizedReason);
      if (_disposed) return;
      if (outcome == BiometricAuthOutcome.authenticated) {
        try {
          _preferences.write(_userId, enabled);
          runInAction(() => biometricEnabled = enabled);
        } on Object {
          runInAction(() => feedback = SecurityFeedback.saveFailed);
        }
      } else {
        runInAction(
          () => feedback = switch (outcome) {
            BiometricAuthOutcome.cancelled => SecurityFeedback.cancelled,
            BiometricAuthOutcome.lockedOut => SecurityFeedback.lockedOut,
            BiometricAuthOutcome.permanentlyLockedOut =>
              SecurityFeedback.permanentlyLockedOut,
            BiometricAuthOutcome.notAvailable => SecurityFeedback.notAvailable,
            _ => SecurityFeedback.failed,
          },
        );
        if (outcome == BiometricAuthOutcome.notAvailable) {
          await _refreshAvailability();
        }
      }
    } finally {
      if (!_disposed) runInAction(() => isConfirming = false);
    }
  }

  @action
  void clearPasswordFailure() {
    if (_disposed || passwordFailure == null) return;
    passwordFailure = null;
  }

  @action
  void clearSessionsFailure() {
    if (_disposed || sessionsFailure == null) return;
    sessionsFailure = null;
  }

  /// Validates the password policy locally before opening a confirmation
  /// dialog or issuing a network request.
  @action
  bool validatePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    if (_disposed) return false;
    final policyError = SecurityPasswordPolicy.validate(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    passwordFailure = policyError;
    return policyError == null;
  }

  @action
  Future<void> loadSessions({bool force = false}) async {
    final account = _accountRepository;
    if (_disposed || account == null) return;
    if (!force && isLoadingSessions) return;
    final loadToken = ++_sessionsLoadToken;
    isLoadingSessions = true;
    sessionsFailure = null;
    try {
      final result = await account.listSessions();
      if (_disposed || loadToken != _sessionsLoadToken) return;
      runInAction(() {
        hasLoadedSessions = true;
        sessions
          ..clear()
          ..addAll(result);
      });
    } on SecurityFailure catch (failure) {
      if (_disposed || loadToken != _sessionsLoadToken) return;
      if (failure is SessionRevokedFailure) {
        await _handleRevokedSession();
        return;
      }
      runInAction(() => sessionsFailure = failure);
    } on Object {
      if (_disposed || loadToken != _sessionsLoadToken) return;
      runInAction(() => sessionsFailure = const UnexpectedResponseFailure());
    } finally {
      if (!_disposed && loadToken == _sessionsLoadToken) {
        runInAction(() => isLoadingSessions = false);
      }
    }
  }

  /// Returns `true` when the password was updated (HTTP 204), `false` on any
  /// failure. On success, reloads the active sessions list so server-side
  /// revocation of other devices is immediately reflected.
  @action
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final account = _accountRepository;
    if (_disposed ||
        account == null ||
        isChangingPassword ||
        isPasswordRateLimited) {
      return false;
    }
    if (!validatePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    )) {
      return false;
    }
    isChangingPassword = true;
    passwordFailure = null;
    try {
      await account.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (_disposed) return false;
      await loadSessions(force: true);
      return true;
    } on SecurityFailure catch (failure) {
      if (_disposed) return false;
      if (failure is SessionRevokedFailure) {
        await _handleRevokedSession();
        return false;
      }
      if (failure is PasswordRateLimitedFailure) {
        _startPasswordRateLimit(failure.retryAfter);
      }
      runInAction(() => passwordFailure = failure);
      return false;
    } on Object {
      if (_disposed) return false;
      runInAction(() => passwordFailure = const UnexpectedResponseFailure());
      return false;
    } finally {
      if (!_disposed) runInAction(() => isChangingPassword = false);
    }
  }

  void _startPasswordRateLimit(Duration? retryAfter) {
    _passwordRateLimitTimer?.cancel();
    if (retryAfter == null || retryAfter <= Duration.zero) {
      isPasswordRateLimited = false;
      return;
    }
    final wait = retryAfter > _maxRateLimitWait
        ? _maxRateLimitWait
        : retryAfter;
    isPasswordRateLimited = true;
    _passwordRateLimitTimer = Timer(wait, () {
      if (_disposed) return;
      runInAction(() => isPasswordRateLimited = false);
    });
  }

  /// Revokes a single session by UUID. Returns `true` on HTTP 204. When the
  /// revoked session is the current one, invokes [onSessionRevoked].
  @action
  Future<bool> revokeSession(ActiveSession target) async {
    final account = _accountRepository;
    if (_disposed ||
        account == null ||
        revokingSessionId != null ||
        isRevokingOthers) {
      return false;
    }
    revokingSessionId = target.id;
    sessionsFailure = null;
    try {
      await account.revokeSession(target.id);
      if (_disposed) return false;
      if (target.current) {
        await _handleRevokedSession();
        return true;
      }
      await loadSessions(force: true);
      return true;
    } on SecurityFailure catch (failure) {
      if (_disposed) return false;
      if (failure is SessionRevokedFailure) {
        await _handleRevokedSession();
        return false;
      }
      runInAction(() => sessionsFailure = failure);
      return false;
    } on Object {
      if (_disposed) return false;
      runInAction(() => sessionsFailure = const UnexpectedResponseFailure());
      return false;
    } finally {
      if (!_disposed) runInAction(() => revokingSessionId = null);
    }
  }

  /// Revokes all other active sessions. Returns `true` on HTTP 204.
  @action
  Future<bool> revokeOtherSessions() async {
    final account = _accountRepository;
    if (_disposed ||
        account == null ||
        isRevokingOthers ||
        revokingSessionId != null) {
      return false;
    }
    isRevokingOthers = true;
    sessionsFailure = null;
    try {
      await account.revokeOtherSessions();
      if (_disposed) return false;
      await loadSessions(force: true);
      return true;
    } on SecurityFailure catch (failure) {
      if (_disposed) return false;
      if (failure is SessionRevokedFailure) {
        await _handleRevokedSession();
        return false;
      }
      runInAction(() => sessionsFailure = failure);
      return false;
    } on Object {
      if (_disposed) return false;
      runInAction(() => sessionsFailure = const UnexpectedResponseFailure());
      return false;
    } finally {
      if (!_disposed) runInAction(() => isRevokingOthers = false);
    }
  }

  Future<void> _handleRevokedSession() async {
    final callback = _sessionRevokedOverride ?? _onSessionRevoked;
    if (callback != null) await callback();
  }

  Future<void> _refreshAvailability() async {
    try {
      final resolved = await _authenticator.availability();
      if (_disposed) return;
      runInAction(() => availability = resolved);
    } on Object {
      // The availability contract never throws; keep the current state.
    }
  }

  Future<BiometricAuthOutcome> _confirm(String localizedReason) async {
    try {
      return await _authenticator.authenticate(
        localizedReason: localizedReason,
      );
    } on Object {
      return BiometricAuthOutcome.failed;
    }
  }

  void dispose() {
    _disposed = true;
    _passwordRateLimitTimer?.cancel();
    _passwordRateLimitTimer = null;
  }
}
