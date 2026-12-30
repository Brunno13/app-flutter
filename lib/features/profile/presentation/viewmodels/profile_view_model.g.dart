// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$ProfileViewModel on ProfileViewModelBase, Store {
  Computed<bool>? _$hasAvatarComputed;

  @override
  bool get hasAvatar => (_$hasAvatarComputed ??= Computed<bool>(
    () => super.hasAvatar,
    name: 'ProfileViewModelBase.hasAvatar',
  )).value;
  Computed<bool>? _$isBusyComputed;

  @override
  bool get isBusy => (_$isBusyComputed ??= Computed<bool>(
    () => super.isBusy,
    name: 'ProfileViewModelBase.isBusy',
  )).value;

  late final _$profileAtom = Atom(
    name: 'ProfileViewModelBase.profile',
    context: context,
  );

  @override
  Profile? get profile {
    _$profileAtom.reportRead();
    return super.profile;
  }

  @override
  set profile(Profile? value) {
    _$profileAtom.reportWrite(value, super.profile, () {
      super.profile = value;
    });
  }

  late final _$isServerConfirmedAtom = Atom(
    name: 'ProfileViewModelBase.isServerConfirmed',
    context: context,
  );

  @override
  bool get isServerConfirmed {
    _$isServerConfirmedAtom.reportRead();
    return super.isServerConfirmed;
  }

  @override
  set isServerConfirmed(bool value) {
    _$isServerConfirmedAtom.reportWrite(value, super.isServerConfirmed, () {
      super.isServerConfirmed = value;
    });
  }

  late final _$avatarRevisionAtom = Atom(
    name: 'ProfileViewModelBase.avatarRevision',
    context: context,
  );

  @override
  int get avatarRevision {
    _$avatarRevisionAtom.reportRead();
    return super.avatarRevision;
  }

  @override
  set avatarRevision(int value) {
    _$avatarRevisionAtom.reportWrite(value, super.avatarRevision, () {
      super.avatarRevision = value;
    });
  }

  late final _$isLoadingAtom = Atom(
    name: 'ProfileViewModelBase.isLoading',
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

  late final _$isSavingNameAtom = Atom(
    name: 'ProfileViewModelBase.isSavingName',
    context: context,
  );

  @override
  bool get isSavingName {
    _$isSavingNameAtom.reportRead();
    return super.isSavingName;
  }

  @override
  set isSavingName(bool value) {
    _$isSavingNameAtom.reportWrite(value, super.isSavingName, () {
      super.isSavingName = value;
    });
  }

  late final _$isChangingPhotoAtom = Atom(
    name: 'ProfileViewModelBase.isChangingPhoto',
    context: context,
  );

  @override
  bool get isChangingPhoto {
    _$isChangingPhotoAtom.reportRead();
    return super.isChangingPhoto;
  }

  @override
  set isChangingPhoto(bool value) {
    _$isChangingPhotoAtom.reportWrite(value, super.isChangingPhoto, () {
      super.isChangingPhoto = value;
    });
  }

  late final _$isRemovingPhotoAtom = Atom(
    name: 'ProfileViewModelBase.isRemovingPhoto',
    context: context,
  );

  @override
  bool get isRemovingPhoto {
    _$isRemovingPhotoAtom.reportRead();
    return super.isRemovingPhoto;
  }

  @override
  set isRemovingPhoto(bool value) {
    _$isRemovingPhotoAtom.reportWrite(value, super.isRemovingPhoto, () {
      super.isRemovingPhoto = value;
    });
  }

  late final _$failureAtom = Atom(
    name: 'ProfileViewModelBase.failure',
    context: context,
  );

  @override
  ProfileFailure? get failure {
    _$failureAtom.reportRead();
    return super.failure;
  }

  @override
  set failure(ProfileFailure? value) {
    _$failureAtom.reportWrite(value, super.failure, () {
      super.failure = value;
    });
  }

  late final _$avatarLoadFailedAtom = Atom(
    name: 'ProfileViewModelBase.avatarLoadFailed',
    context: context,
  );

  @override
  bool get avatarLoadFailed {
    _$avatarLoadFailedAtom.reportRead();
    return super.avatarLoadFailed;
  }

  @override
  set avatarLoadFailed(bool value) {
    _$avatarLoadFailedAtom.reportWrite(value, super.avatarLoadFailed, () {
      super.avatarLoadFailed = value;
    });
  }

  late final _$loadAsyncAction = AsyncAction(
    'ProfileViewModelBase.load',
    context: context,
  );

  @override
  Future<void> load() {
    return _$loadAsyncAction.run(() => super.load());
  }

  late final _$saveNameAsyncAction = AsyncAction(
    'ProfileViewModelBase.saveName',
    context: context,
  );

  @override
  Future<bool> saveName(String name) {
    return _$saveNameAsyncAction.run(() => super.saveName(name));
  }

  late final _$changePhotoAsyncAction = AsyncAction(
    'ProfileViewModelBase.changePhoto',
    context: context,
  );

  @override
  Future<void> changePhoto(AvatarImageOrigin origin) {
    return _$changePhotoAsyncAction.run(() => super.changePhoto(origin));
  }

  late final _$removePhotoAsyncAction = AsyncAction(
    'ProfileViewModelBase.removePhoto',
    context: context,
  );

  @override
  Future<void> removePhoto() {
    return _$removePhotoAsyncAction.run(() => super.removePhoto());
  }

  late final _$ProfileViewModelBaseActionController = ActionController(
    name: 'ProfileViewModelBase',
    context: context,
  );

  @override
  void confirmExternalSync() {
    final _$actionInfo = _$ProfileViewModelBaseActionController.startAction(
      name: 'ProfileViewModelBase.confirmExternalSync',
    );
    try {
      return super.confirmExternalSync();
    } finally {
      _$ProfileViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearFailure() {
    final _$actionInfo = _$ProfileViewModelBaseActionController.startAction(
      name: 'ProfileViewModelBase.clearFailure',
    );
    try {
      return super.clearFailure();
    } finally {
      _$ProfileViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
profile: ${profile},
isServerConfirmed: ${isServerConfirmed},
avatarRevision: ${avatarRevision},
isLoading: ${isLoading},
isSavingName: ${isSavingName},
isChangingPhoto: ${isChangingPhoto},
isRemovingPhoto: ${isRemovingPhoto},
failure: ${failure},
avatarLoadFailed: ${avatarLoadFailed},
hasAvatar: ${hasAvatar},
isBusy: ${isBusy}
    ''';
  }
}
