import 'dart:async';

import 'package:app_flutter/features/profile/presentation/viewmodels/profile_view_model.dart';
import 'package:app_flutter/features/profile/presentation/views/profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Profile screen page: renders the view-model shared with the edit
/// profile screen.
///
/// The view-model belongs to the session and is owned by the composition
/// root, so a name or photo confirmed on the edit profile screen is
/// visible here immediately. The page triggers the initial read and
/// forwards actions; it never creates or disposes the view-model.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.viewModel,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onSignOut,
    required this.onEditProfile,
    required this.onSecurity,
    this.onSync,
    this.pendingSyncModulesCount = 0,
    super.key,
  });

  /// View-model shared with the edit profile screen.
  final ProfileViewModel viewModel;

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onSignOut;
  final VoidCallback onEditProfile;
  final VoidCallback onSecurity;
  final VoidCallback? onSync;

  /// Number of distinct modules with pending local changes in the Sync Center.
  final int pendingSyncModulesCount;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.viewModel.load());
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      unawaited(widget.viewModel.load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.viewModel;
    return Observer(
      builder: (_) => ProfileView(
        profile: model.profile,
        avatarBytes: model.avatarBytes,
        avatarRevision: model.avatarRevision,
        isLoading: model.isLoading,
        themeMode: widget.themeMode,
        onThemeChanged: widget.onThemeChanged,
        onSignOut: widget.onSignOut,
        onEditProfile: widget.onEditProfile,
        onSecurity: widget.onSecurity,
        onSync: widget.onSync,
        pendingSyncModulesCount: widget.pendingSyncModulesCount,
      ),
    );
  }
}
