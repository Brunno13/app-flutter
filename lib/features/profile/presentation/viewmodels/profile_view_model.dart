import 'dart:async';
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
  ) {
    final cached = _repository.readCachedProfile();
    if (cached != null) {
      _applySnapshot(cached, announce: false);
    }
    _profileSubscription = _repository.watchProfile().listen(
      _applySnapshot,
      onError: (Object _) {},
    );
  }

  final ProfileRepository _repository;
  final AvatarImagePicker _picker;
  final AvatarImageConverter _converter;
  final ProfileDisplayNameSink _displayNameSink;

  /// Optional callback invoked when a live read confirms profile metadata and
  /// avatar bytes (when present). Set by the composition root.
  void Function()? onServerSyncConfirmed;

  StreamSubscription<ProfileSnapshot?>? _profileSubscription;
  bool _disposed = false;

  void _applySnapshot(ProfileSnapshot? snapshot, {bool announce = true}) {
    if (_disposed) return;
    final nextBytes = snapshot?.avatarBytes;
    final newName = snapshot?.profile.name;
    final changed = profile?.name != newName;
    final avatarChanged = !_sameBytes(_avatarBytes, nextBytes);
    runInAction(() {
      profile = snapshot?.profile;
      if (snapshot == null) isServerConfirmed = false;
      if (avatarChanged) {
        _avatarBytes = nextBytes;
        avatarRevision++;
      }
    });
    if (announce && changed && newName != null) {
      _displayNameSink.accept(newName);
    }
  }

  void _reportFailure(ProfileFailure error) {
    runInAction(() {
      if (isProfileServiceUnavailableFailure(error) ||
          error is ProfileSyncFailure) {
        isServerConfirmed = false;
      }
      failure = error;
    });
  }

  void _confirmSnapshot() {
    final current = _repository.readCachedProfile();
    if (current == null) throw const ProfileSyncFailure();
    _applySnapshot(current);
    runInAction(() => isServerConfirmed = true);
  }

  static bool _sameBytes(Uint8List? a, Uint8List? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Uint8List? _avatarBytes;

  /// The current local snapshot. Only [isServerConfirmed] enables editing.
  @observable
  Profile? profile;

  /// True after a live server read or write succeeded in this session and
  /// false before the first live confirmation or after a service-unavailable
  /// failure.
  @observable
  bool isServerConfirmed = false;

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

  /// Confirms the cached snapshot after an external live sync (for example
  /// `Configurações do app` in the Synchronization Center) so editing unlocks
  /// and transient offline failures clear without requiring another fetch.
  @action
  void confirmExternalSync() {
    if (_disposed) return;
    final current = _repository.readCachedProfile();
    if (current == null) return;
    _applySnapshot(current);
    isServerConfirmed = true;
    failure = null;
    avatarLoadFailed = false;
  }

  /// Reads the confirmed profile, then the avatar bytes the metadata
  /// confirms. A cached photo stays visible when its download fails.
  @action
  Future<void> load() async {
    if (_disposed || isLoading) return;
    isLoading = true;
    failure = null;
    avatarLoadFailed = false;
    try {
      await _repository.fetchProfile();
      if (_disposed) return;
      _confirmSnapshot();
      await _syncAvatarBytes();
      if (!_disposed &&
          isServerConfirmed &&
          (profile?.avatar == null || !avatarLoadFailed)) {
        onServerSyncConfirmed?.call();
      }
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      _reportFailure(error);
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
      await _repository.updateName(trimmed);
      if (_disposed) return false;
      _confirmSnapshot();
      return true;
    } on ProfileFailure catch (error) {
      if (_disposed) return false;
      if (error is ConflictFailure) {
        await load();
        if (_disposed) return false;
        runInAction(() => failure = error);
        return false;
      }
      _reportFailure(error);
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
      await _repository.uploadAvatar(png);
      if (_disposed) return;
      _confirmSnapshot();
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      if (error is ConflictFailure) {
        // Reload the confirmed state, then keep the conflict guidance.
        await load();
        if (_disposed) return;
        runInAction(() => failure = error);
        return;
      }
      _reportFailure(error);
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
      _confirmSnapshot();
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      _reportFailure(error);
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
    unawaited(_profileSubscription?.cancel());
    _profileSubscription = null;
  }

  Future<void> _syncAvatarBytes() async {
    if (profile?.avatar == null) return;
    try {
      await _repository.downloadAvatar();
      if (_disposed) return;
      _confirmSnapshot();
    } on ProfileFailure catch (error) {
      if (_disposed) return;
      // Keep the previously shown photo visible on a failed download.
      runInAction(() {
        failure = error;
        if (error is ProfileSyncFailure) isServerConfirmed = false;
        avatarLoadFailed = true;
      });
    }
  }
}
