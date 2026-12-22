import 'dart:async';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:app_flutter/features/profile/presentation/viewmodels/profile_view_model.dart';
import 'package:app_flutter/features/profile/presentation/views/profile_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Profile screen page: owns the view-model lifecycle of the route.
///
/// The view-model is factory-scoped and created exactly once for this
/// route instance; [ProfileViewModel.dispose] releases it when the route
/// leaves the tree, so late responses of in-flight operations are
/// discarded. The page passes the state explicitly to the view and owns
/// the name dialog and the photo sheet.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.createViewModel,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onSignOut,
    super.key,
  });

  /// Builds the view-model of this route instance.
  final ProfileViewModel Function() createViewModel;

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onSignOut;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileViewModel _model;

  @override
  void initState() {
    super.initState();
    _model = widget.createViewModel();
    unawaited(_model.load());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _editName() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _NameEditDialog(viewModel: _model),
    );
  }

  Future<void> _showPhotoActions() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.profileTakePhoto),
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_model.changePhoto(AvatarImageOrigin.camera));
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.profileChooseFromGallery),
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_model.changePhoto(AvatarImageOrigin.gallery));
                },
              ),
              if (_model.hasAvatar)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(l10n.profileRemovePhoto),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    unawaited(_model.removePhoto());
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) => ProfileView(
        profile: _model.profile,
        avatarBytes: _model.avatarBytes,
        isLoading: _model.isLoading,
        isBusy: _model.isBusy,
        failure: _model.failure,
        themeMode: widget.themeMode,
        onThemeChanged: widget.onThemeChanged,
        onSignOut: widget.onSignOut,
        onEditName: _editName,
        onChangePhoto: _showPhotoActions,
        onRetry: _model.load,
      ),
    );
  }
}

/// Dialog that edits the display name. It closes only when the server
/// confirmed the write; any failure keeps the dialog and its text open.
class _NameEditDialog extends StatefulWidget {
  const _NameEditDialog({required this.viewModel});

  final ProfileViewModel viewModel;

  @override
  State<_NameEditDialog> createState() => _NameEditDialogState();
}

class _NameEditDialogState extends State<_NameEditDialog> {
  late final TextEditingController _controller;
  ProfileFailure? _dialogFailure;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.viewModel.profile?.name ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final model = widget.viewModel;
    setState(() => _dialogFailure = null);
    final saved = await model.saveName(_controller.text);
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context);
      return;
    }
    final latestFailure = model.failure;
    setState(() {
      _dialogFailure = latestFailure;
      if (latestFailure is ConflictFailure && model.profile != null) {
        final refreshed = model.profile!.name;
        _controller
          ..text = refreshed
          ..selection = TextSelection.collapsed(offset: refreshed.length);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final model = widget.viewModel;
    return Observer(
      builder: (_) {
        final saving = model.isSavingName;
        final error = _dialogFailure;
        final errorMessage = error == null
            ? null
            : describeProfileFailure(l10n, error);
        return AlertDialog(
          title: Text(l10n.profileEditName),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                maxLength: ProfileRepository.maxNameLength,
                decoration: InputDecoration(
                  labelText: l10n.profileNameLabel,
                  errorText: error is InvalidNameFailure ? errorMessage : null,
                ),
                onSubmitted: saving ? null : (_) => unawaited(_save()),
              ),
              if (error != null && error is! InvalidNameFailure) ...[
                const SizedBox(height: 8),
                Text(
                  errorMessage!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: Text(l10n.profileCancel),
            ),
            ElevatedButton(
              onPressed: saving ? null : () => unawaited(_save()),
              child: Text(
                saving ? l10n.profileSavingName : l10n.profileSaveName,
              ),
            ),
          ],
        );
      },
    );
  }
}
