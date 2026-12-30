// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$AuthViewModel on AuthViewModelBase, Store {
  Computed<bool>? _$canSubmitComputed;

  @override
  bool get canSubmit => (_$canSubmitComputed ??= Computed<bool>(
    () => super.canSubmit,
    name: 'AuthViewModelBase.canSubmit',
  )).value;
  Computed<bool>? _$isRateLimitedComputed;

  @override
  bool get isRateLimited => (_$isRateLimitedComputed ??= Computed<bool>(
    () => super.isRateLimited,
    name: 'AuthViewModelBase.isRateLimited',
  )).value;

  late final _$isSubmittingAtom = Atom(
    name: 'AuthViewModelBase.isSubmitting',
    context: context,
  );

  @override
  bool get isSubmitting {
    _$isSubmittingAtom.reportRead();
    return super.isSubmitting;
  }

  @override
  set isSubmitting(bool value) {
    _$isSubmittingAtom.reportWrite(value, super.isSubmitting, () {
      super.isSubmitting = value;
    });
  }

  late final _$failureAtom = Atom(
    name: 'AuthViewModelBase.failure',
    context: context,
  );

  @override
  AuthFailure? get failure {
    _$failureAtom.reportRead();
    return super.failure;
  }

  @override
  set failure(AuthFailure? value) {
    _$failureAtom.reportWrite(value, super.failure, () {
      super.failure = value;
    });
  }

  late final _$submitAsyncAction = AsyncAction(
    'AuthViewModelBase.submit',
    context: context,
  );

  @override
  Future<void> submit() {
    return _$submitAsyncAction.run(() => super.submit());
  }

  late final _$AuthViewModelBaseActionController = ActionController(
    name: 'AuthViewModelBase',
    context: context,
  );

  @override
  void setEmail(String value) {
    final _$actionInfo = _$AuthViewModelBaseActionController.startAction(
      name: 'AuthViewModelBase.setEmail',
    );
    try {
      return super.setEmail(value);
    } finally {
      _$AuthViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setPassword(String value) {
    final _$actionInfo = _$AuthViewModelBaseActionController.startAction(
      name: 'AuthViewModelBase.setPassword',
    );
    try {
      return super.setPassword(value);
    } finally {
      _$AuthViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearFailure() {
    final _$actionInfo = _$AuthViewModelBaseActionController.startAction(
      name: 'AuthViewModelBase.clearFailure',
    );
    try {
      return super.clearFailure();
    } finally {
      _$AuthViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isSubmitting: ${isSubmitting},
failure: ${failure},
canSubmit: ${canSubmit},
isRateLimited: ${isRateLimited}
    ''';
  }
}
