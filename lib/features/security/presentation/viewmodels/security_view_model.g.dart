// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'security_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$SecurityViewModel on SecurityViewModelBase, Store {
  Computed<bool>? _$canToggleComputed;

  @override
  bool get canToggle => (_$canToggleComputed ??= Computed<bool>(
    () => super.canToggle,
    name: 'SecurityViewModelBase.canToggle',
  )).value;
  Computed<bool>? _$isBusyComputed;

  @override
  bool get isBusy => (_$isBusyComputed ??= Computed<bool>(
    () => super.isBusy,
    name: 'SecurityViewModelBase.isBusy',
  )).value;
  Computed<bool>? _$hasOtherSessionsComputed;

  @override
  bool get hasOtherSessions => (_$hasOtherSessionsComputed ??= Computed<bool>(
    () => super.hasOtherSessions,
    name: 'SecurityViewModelBase.hasOtherSessions',
  )).value;
  Computed<bool>? _$switchIsOnComputed;

  @override
  bool get switchIsOn => (_$switchIsOnComputed ??= Computed<bool>(
    () => super.switchIsOn,
    name: 'SecurityViewModelBase.switchIsOn',
  )).value;

  late final _$isLoadingAtom = Atom(
    name: 'SecurityViewModelBase.isLoading',
    context: context,
  );

  @override
  bool get isLoading {
    _$isLoadingAtom.reportRead();
    return super.isLoading;
  }

  @override
  set isLoading(bool value) {
    _$isLoadingAtom.reportWrite(value, super.isLoading, () {
      super.isLoading = value;
    });
  }

  late final _$isConfirmingAtom = Atom(
    name: 'SecurityViewModelBase.isConfirming',
    context: context,
  );

  @override
  bool get isConfirming {
    _$isConfirmingAtom.reportRead();
    return super.isConfirming;
  }

  @override
  set isConfirming(bool value) {
    _$isConfirmingAtom.reportWrite(value, super.isConfirming, () {
      super.isConfirming = value;
    });
  }

  late final _$readFailedAtom = Atom(
    name: 'SecurityViewModelBase.readFailed',
    context: context,
  );

  @override
  bool get readFailed {
    _$readFailedAtom.reportRead();
    return super.readFailed;
  }

  @override
  set readFailed(bool value) {
    _$readFailedAtom.reportWrite(value, super.readFailed, () {
      super.readFailed = value;
    });
  }

  late final _$availabilityAtom = Atom(
    name: 'SecurityViewModelBase.availability',
    context: context,
  );

  @override
  BiometricAvailability? get availability {
    _$availabilityAtom.reportRead();
    return super.availability;
  }

  @override
  set availability(BiometricAvailability? value) {
    _$availabilityAtom.reportWrite(value, super.availability, () {
      super.availability = value;
    });
  }

  late final _$biometricEnabledAtom = Atom(
    name: 'SecurityViewModelBase.biometricEnabled',
    context: context,
  );

  @override
  bool get biometricEnabled {
    _$biometricEnabledAtom.reportRead();
    return super.biometricEnabled;
  }

  @override
  set biometricEnabled(bool value) {
    _$biometricEnabledAtom.reportWrite(value, super.biometricEnabled, () {
      super.biometricEnabled = value;
    });
  }

  late final _$feedbackAtom = Atom(
    name: 'SecurityViewModelBase.feedback',
    context: context,
  );

  @override
  SecurityFeedback? get feedback {
    _$feedbackAtom.reportRead();
    return super.feedback;
  }

  @override
  set feedback(SecurityFeedback? value) {
    _$feedbackAtom.reportWrite(value, super.feedback, () {
      super.feedback = value;
    });
  }

  late final _$sessionsAtom = Atom(
    name: 'SecurityViewModelBase.sessions',
    context: context,
  );

  @override
  ObservableList<ActiveSession> get sessions {
    _$sessionsAtom.reportRead();
    return super.sessions;
  }

  @override
  set sessions(ObservableList<ActiveSession> value) {
    _$sessionsAtom.reportWrite(value, super.sessions, () {
      super.sessions = value;
    });
  }

  late final _$isLoadingSessionsAtom = Atom(
    name: 'SecurityViewModelBase.isLoadingSessions',
    context: context,
  );

  @override
  bool get isLoadingSessions {
    _$isLoadingSessionsAtom.reportRead();
    return super.isLoadingSessions;
  }

  @override
  set isLoadingSessions(bool value) {
    _$isLoadingSessionsAtom.reportWrite(value, super.isLoadingSessions, () {
      super.isLoadingSessions = value;
    });
  }

  late final _$hasLoadedSessionsAtom = Atom(
    name: 'SecurityViewModelBase.hasLoadedSessions',
    context: context,
  );

  @override
  bool get hasLoadedSessions {
    _$hasLoadedSessionsAtom.reportRead();
    return super.hasLoadedSessions;
  }

  @override
  set hasLoadedSessions(bool value) {
    _$hasLoadedSessionsAtom.reportWrite(value, super.hasLoadedSessions, () {
      super.hasLoadedSessions = value;
    });
  }

  late final _$isChangingPasswordAtom = Atom(
    name: 'SecurityViewModelBase.isChangingPassword',
    context: context,
  );

  @override
  bool get isChangingPassword {
    _$isChangingPasswordAtom.reportRead();
    return super.isChangingPassword;
  }

  @override
  set isChangingPassword(bool value) {
    _$isChangingPasswordAtom.reportWrite(value, super.isChangingPassword, () {
      super.isChangingPassword = value;
    });
  }

  late final _$isPasswordRateLimitedAtom = Atom(
    name: 'SecurityViewModelBase.isPasswordRateLimited',
    context: context,
  );

  @override
  bool get isPasswordRateLimited {
    _$isPasswordRateLimitedAtom.reportRead();
    return super.isPasswordRateLimited;
  }

  @override
  set isPasswordRateLimited(bool value) {
    _$isPasswordRateLimitedAtom.reportWrite(
      value,
      super.isPasswordRateLimited,
      () {
        super.isPasswordRateLimited = value;
      },
    );
  }

  late final _$revokingSessionIdAtom = Atom(
    name: 'SecurityViewModelBase.revokingSessionId',
    context: context,
  );

  @override
  String? get revokingSessionId {
    _$revokingSessionIdAtom.reportRead();
    return super.revokingSessionId;
  }

  @override
  set revokingSessionId(String? value) {
    _$revokingSessionIdAtom.reportWrite(value, super.revokingSessionId, () {
      super.revokingSessionId = value;
    });
  }

  late final _$isRevokingOthersAtom = Atom(
    name: 'SecurityViewModelBase.isRevokingOthers',
    context: context,
  );

  @override
  bool get isRevokingOthers {
    _$isRevokingOthersAtom.reportRead();
    return super.isRevokingOthers;
  }

  @override
  set isRevokingOthers(bool value) {
    _$isRevokingOthersAtom.reportWrite(value, super.isRevokingOthers, () {
      super.isRevokingOthers = value;
    });
  }

  late final _$sessionsFailureAtom = Atom(
    name: 'SecurityViewModelBase.sessionsFailure',
    context: context,
  );

  @override
  SecurityFailure? get sessionsFailure {
    _$sessionsFailureAtom.reportRead();
    return super.sessionsFailure;
  }

  @override
  set sessionsFailure(SecurityFailure? value) {
    _$sessionsFailureAtom.reportWrite(value, super.sessionsFailure, () {
      super.sessionsFailure = value;
    });
  }

  late final _$passwordFailureAtom = Atom(
    name: 'SecurityViewModelBase.passwordFailure',
    context: context,
  );

  @override
  SecurityFailure? get passwordFailure {
    _$passwordFailureAtom.reportRead();
    return super.passwordFailure;
  }

  @override
  set passwordFailure(SecurityFailure? value) {
    _$passwordFailureAtom.reportWrite(value, super.passwordFailure, () {
      super.passwordFailure = value;
    });
  }

  late final _$loadAsyncAction = AsyncAction(
    'SecurityViewModelBase.load',
    context: context,
  );

  @override
  Future<void> load() {
    return _$loadAsyncAction.run(() => super.load());
  }

  late final _$refreshAvailabilityAsyncAction = AsyncAction(
    'SecurityViewModelBase.refreshAvailability',
    context: context,
  );

  @override
  Future<void> refreshAvailability() {
    return _$refreshAvailabilityAsyncAction.run(
      () => super.refreshAvailability(),
    );
  }

  late final _$setBiometricEnabledAsyncAction = AsyncAction(
    'SecurityViewModelBase.setBiometricEnabled',
    context: context,
  );

  @override
  Future<void> setBiometricEnabled(
    bool enabled, {
    required String localizedReason,
  }) {
    return _$setBiometricEnabledAsyncAction.run(
      () =>
          super.setBiometricEnabled(enabled, localizedReason: localizedReason),
    );
  }

  late final _$loadSessionsAsyncAction = AsyncAction(
    'SecurityViewModelBase.loadSessions',
    context: context,
  );

  @override
  Future<void> loadSessions({bool force = false}) {
    return _$loadSessionsAsyncAction.run(
      () => super.loadSessions(force: force),
    );
  }

  late final _$changePasswordAsyncAction = AsyncAction(
    'SecurityViewModelBase.changePassword',
    context: context,
  );

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _$changePasswordAsyncAction.run(
      () => super.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  late final _$revokeSessionAsyncAction = AsyncAction(
    'SecurityViewModelBase.revokeSession',
    context: context,
  );

  @override
  Future<bool> revokeSession(ActiveSession target) {
    return _$revokeSessionAsyncAction.run(() => super.revokeSession(target));
  }

  late final _$revokeOtherSessionsAsyncAction = AsyncAction(
    'SecurityViewModelBase.revokeOtherSessions',
    context: context,
  );

  @override
  Future<bool> revokeOtherSessions() {
    return _$revokeOtherSessionsAsyncAction.run(
      () => super.revokeOtherSessions(),
    );
  }

  late final _$SecurityViewModelBaseActionController = ActionController(
    name: 'SecurityViewModelBase',
    context: context,
  );

  @override
  void clearPasswordFailure() {
    final _$actionInfo = _$SecurityViewModelBaseActionController.startAction(
      name: 'SecurityViewModelBase.clearPasswordFailure',
    );
    try {
      return super.clearPasswordFailure();
    } finally {
      _$SecurityViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearSessionsFailure() {
    final _$actionInfo = _$SecurityViewModelBaseActionController.startAction(
      name: 'SecurityViewModelBase.clearSessionsFailure',
    );
    try {
      return super.clearSessionsFailure();
    } finally {
      _$SecurityViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  bool validatePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    final _$actionInfo = _$SecurityViewModelBaseActionController.startAction(
      name: 'SecurityViewModelBase.validatePassword',
    );
    try {
      return super.validatePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } finally {
      _$SecurityViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isLoading: ${isLoading},
isConfirming: ${isConfirming},
readFailed: ${readFailed},
availability: ${availability},
biometricEnabled: ${biometricEnabled},
feedback: ${feedback},
sessions: ${sessions},
isLoadingSessions: ${isLoadingSessions},
hasLoadedSessions: ${hasLoadedSessions},
isChangingPassword: ${isChangingPassword},
isPasswordRateLimited: ${isPasswordRateLimited},
revokingSessionId: ${revokingSessionId},
isRevokingOthers: ${isRevokingOthers},
sessionsFailure: ${sessionsFailure},
passwordFailure: ${passwordFailure},
canToggle: ${canToggle},
isBusy: ${isBusy},
hasOtherSessions: ${hasOtherSessions},
switchIsOn: ${switchIsOn}
    ''';
  }
}
