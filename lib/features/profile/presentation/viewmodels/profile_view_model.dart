import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_converter.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:app_flutter/features/profile/domain/services/profile_display_name_sink.dart';
import 'package:injectable/injectable.dart';
import 'package:mobx/mobx.dart';

part 'profile_view_model.g.dart';

/// Screen view-model of the profile slice.
///
/// Factory-scoped with an explicit lifecycle: [dispose] marks the instance
/// unusable and late responses of in-flight operations are discarded. It
/// holds UI state only and never imports Data. The avatar bytes stay
/// outside the observable state on purpose: the generated view-model
/// toString must never dump photo bytes, and no UI reacts to the bytes
/// themselves — [avatarRevision] is the observable that invalidates the
/// readers.
@injectable
class ProfileViewModel = ProfileViewModelBase with _$ProfileViewModel;

abstract class ProfileViewModelBase with Store {
  ProfileViewModelBase(
    this._repository,
    this._picker,
    this._converter,
    this._displayNameSink,
  );

  final ProfileRepository _repository;
  final AvatarImagePicker _picker;
  final AvatarImageConverter _converter;
  final ProfileDisplayNameSink _displayNameSink;
  bool _disposed = false;

  Uint8List? _avatarBytes;

  /// The server-confirmed profile of the holder, or null before the first
  /// successful read.
  @observable
  Profile? profile;

  /// Bumped whenever the displayed avatar bytes change; the observable
  /// stand-in of [avatarBytes].
  @observable
  int avatarRevision = 0;

  @observable
  bool isLoading = false;

  @observable
  bool isSavingName = false;

  @observable
  bool isChangingPhoto = false;

  @observable
  bool isRemovingPhoto = false;

  @observable
  ProfileFailure? failure;

  /// True when the latest [failure] came from downloading the avatar bytes
  /// after [profile] was already confirmed, so the edit screen can offer a
  /// retry action without hiding the name form.
  @observable
  bool avatarLoadFailed = false;

  /// The display name confirmed by the server, or null before the first
  /// successful read.
  String? get displayName => profile?.name;

  /// The bytes currently displayed for the avatar, or null while no photo
  /// is shown. Not observable by design; [avatarRevision] invalidates the
  /// readers.
  Uint8List? get avatarBytes => _avatarBytes;

  /// Whether a confirmed photo exists for the holder.
  @computed
  bool get hasAvatar => profile?.avatar != null;

  /// Whether any profile operation is in flight.
  @computed
  bool get isBusy =>
      isLoading || isSavingName || isChangingPhoto || isRemovingPhoto;

  /// Reads the confirmed profile, then the avatar bytes the metadata
  /// confirms. A cached photo stays visible when its download fails.
  @action
  Future<void> load() async {
    if (_disposed || isLoading) return;
    isLoading = true;
    failure = null;
    avatarLoadFailed = false;
    try {
      final fresh = await _repository.fetchProfile();
      if (_disposed) return;
      runInAction(() {
        profile = fresh;
        failure = null;
        avatarLoadFailed = false;
      });
      _displayNameSink.accept(fresh.name);
      await _syncAvatarBytes();
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      runInAction(() => failure = error);
    } finally {
      if (!_disposed) runInAction(() => isLoading = false);
    }
  }

  /// Persists a trimmed display name. Returns true only when the server
  /// confirmed the write; a conflict reloads the confirmed state and keeps
  /// the failure guidance for a manual retry.
  @action
  Future<bool> saveName(String name) async {
    if (_disposed || isBusy) return false;
    final trimmed = name.trim();
    if (trimmed.length < ProfileRepository.minNameLength ||
        trimmed.length > ProfileRepository.maxNameLength) {
      // The contract validates after trimming; a malformed value must not
      // spend a request.
      failure = const InvalidNameFailure();
      avatarLoadFailed = false;
      return false;
    }
    isSavingName = true;
    failure = null;
    avatarLoadFailed = false;
    try {
      final updated = await _repository.updateName(trimmed);
      if (_disposed) return false;
      runInAction(() {
        profile = updated;
        failure = null;
      });
      _displayNameSink.accept(updated.name);
      return true;
    } on ProfileFailure catch (error) {
      if (_disposed) return false;
      if (error is ConflictFailure) {
        await load();
        if (_disposed) return false;
        runInAction(() => failure = error);
        return false;
      }
      runInAction(() => failure = error);
      return false;
    } finally {
      if (!_disposed) runInAction(() => isSavingName = false);
    }
  }

  /// Picks an image from [origin], converts it to the contract shape and
  /// uploads it. A cancelled selection is silent; any failure keeps the
  /// previous photo visible.
  @action
  Future<void> changePhoto(AvatarImageOrigin origin) async {
    if (_disposed || isBusy) return;
    isChangingPhoto = true;
    failure = null;
    avatarLoadFailed = false;
    try {
      final source = await _picker.pick(origin);
      if (_disposed) return;
      if (source == null) return;
      final png = await _converter.convert(source);
      if (_disposed) return;
      final updated = await _repository.uploadAvatar(png);
      if (_disposed) return;
      runInAction(() {
        profile = updated;
        _avatarBytes = png;
        avatarRevision++;
        failure = null;
      });
      _displayNameSink.accept(updated.name);
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      if (error is ConflictFailure) {
        // Reload the confirmed state, then keep the conflict guidance.
        await load();
        if (_disposed) return;
        runInAction(() => failure = error);
        return;
      }
      runInAction(() => failure = error);
    } on Object {
      // Platform picker failures (missing camera app, declined permission).
      if (_disposed) return;
      runInAction(() => failure = const UnexpectedResponseFailure());
    } finally {
      if (!_disposed) runInAction(() => isChangingPhoto = false);
    }
  }

  /// Removes the photo through the confirmed deletion. The removal is
  /// idempotent on the server, so a repeat stays a no-op.
  @action
  Future<void> removePhoto() async {
    if (_disposed || isBusy) return;
    isRemovingPhoto = true;
    failure = null;
    avatarLoadFailed = false;
    try {
      await _repository.deleteAvatar();
      if (_disposed) return;
      runInAction(() {
        _avatarBytes = null;
        avatarRevision++;
        final current = profile;
        if (current != null && current.avatar != null) {
          profile = Profile(
            id: current.id,
            name: current.name,
            email: current.email,
            avatar: null,
          );
        }
        failure = null;
      });
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      runInAction(() => failure = error);
    } finally {
      if (!_disposed) runInAction(() => isRemovingPhoto = false);
    }
  }

  /// Clears transient error guidance from the shared view-model without
  /// touching the confirmed profile or cached avatar bytes.
  @action
  void clearFailure() {
    if (_disposed) return;
    failure = null;
    avatarLoadFailed = false;
  }

  /// Marks the instance unusable; late responses are discarded and no
  /// further state change is published.
  void dispose() {
    _disposed = true;
  }

  Future<void> _syncAvatarBytes() async {
    if (profile?.avatar == null) {
      // The confirmed read carries no photo: clear a previously shown one.
      runInAction(() {
        _avatarBytes = null;
        avatarRevision++;
      });
      return;
    }
    try {
      final bytes = await _repository.downloadAvatar();
      if (_disposed) return;
      runInAction(() {
        _avatarBytes = bytes;
        avatarRevision++;
        if (bytes == null) {
          final current = profile;
          if (current != null && current.avatar != null) {
            profile = Profile(
              id: current.id,
              name: current.name,
              email: current.email,
              avatar: null,
            );
          }
        }
      });
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      // Keep the previously shown photo visible on a failed download.
      runInAction(() {
        failure = error;
        avatarLoadFailed = true;
      });
    }
  }
}
