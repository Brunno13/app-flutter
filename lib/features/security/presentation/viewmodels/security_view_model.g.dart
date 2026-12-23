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

  @override
  String toString() {
    return '''
isLoading: ${isLoading},
isConfirming: ${isConfirming},
readFailed: ${readFailed},
availability: ${availability},
biometricEnabled: ${biometricEnabled},
feedback: ${feedback},
canToggle: ${canToggle},
isBusy: ${isBusy},
switchIsOn: ${switchIsOn}
    ''';
  }
}
