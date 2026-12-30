import 'dart:typed_data';

import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';

/// An [EditProfileView] with static state for tests that only need the
/// screen rendered (navigation, localization, layout, interactions),
/// without a view-model. The controller defaults to the fixture name;
/// pass [nameController] to inspect or drive the draft.
EditProfileView staticEditProfileView({
  Profile? profile,
  bool noProfile = false,
  String name = 'Test User',
  Uint8List? avatarBytes,
  bool isLoading = false,
  bool isBusy = false,
  bool isSavingName = false,
  bool isUpdatingPhoto = false,
  bool canRetryAvatar = false,
  bool showSavedConfirmation = false,
  ProfileFailure? failure,
  TextEditingController? nameController,
  VoidCallback? onChangePhoto,
  VoidCallback? onSaveChanges,
  VoidCallback? onRetry,
  VoidCallback? onDismissFailure,
}) => EditProfileView(
  profile: noProfile
      ? null
      : profile ??
            Profile(
              id: 'user-fixture',
              name: name,
              email: 'tester@example.org',
              avatar: null,
            ),
  avatarBytes: avatarBytes,
  avatarRevision: 0,
  isLoading: isLoading,
  isBusy: isBusy,
  isSavingName: isSavingName,
  isUpdatingPhoto: isUpdatingPhoto,
  canRetryAvatar: canRetryAvatar,
  showSavedConfirmation: showSavedConfirmation,
  failure: failure,
  nameController:
      nameController ?? TextEditingController(text: noProfile ? '' : name),
  onChangePhoto: onChangePhoto ?? () {},
  onSaveChanges: onSaveChanges ?? () {},
  onRetry: onRetry ?? () {},
  onDismissFailure: onDismissFailure,
);
