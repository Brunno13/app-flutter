import 'dart:typed_data';

import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';

/// A [ProfileView] with static state for tests that only need the screen
/// rendered (navigation, localization, layout, interactions), without a
/// view-model.
ProfileView staticProfileView({
  Profile? profile,
  bool noProfile = false,
  String name = 'Test User',
  String email = 'tester@example.org',
  Uint8List? avatarBytes,
  ThemeMode themeMode = ThemeMode.light,
  ValueChanged<ThemeMode>? onThemeChanged,
  VoidCallback? onSignOut,
  VoidCallback? onEditProfile,
  VoidCallback? onSecurity,
  VoidCallback? onSync,
  int pendingSyncModulesCount = 0,
}) => ProfileView(
  profile: noProfile
      ? null
      : profile ??
            Profile(id: 'user-fixture', name: name, email: email, avatar: null),
  avatarBytes: avatarBytes,
  avatarRevision: 0,
  themeMode: themeMode,
  onThemeChanged: onThemeChanged ?? (_) {},
  onSignOut: onSignOut ?? () {},
  onEditProfile: onEditProfile ?? () {},
  onSecurity: onSecurity ?? () {},
  onSync: onSync ?? () {},
  pendingSyncModulesCount: pendingSyncModulesCount,
);
