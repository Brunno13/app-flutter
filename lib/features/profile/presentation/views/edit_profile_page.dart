import 'dart:async';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:app_flutter/features/profile/presentation/viewmodels/profile_view_model.dart';
import 'package:app_flutter/features/profile/presentation/views/edit_profile_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Edit profile screen page: owns the name draft and the photo sheet.
///
/// The view-model is shared with the profile screen for the whole session
/// and owned by the composition root, so this page never creates or
/// disposes it. Confirmed writes travel through the same repository the
/// profile screen reads, and both screens reflect them immediately.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({required this.viewModel, super.key});

  /// View-model shared with the profile screen.
  final ProfileViewModel viewModel;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final ProfileViewModel _model;
  late final TextEditingController _nameController;
  bool _showSavedConfirmation = false;
  bool _isSeeding = false;

  @override
  void initState() {
    super.initState();
    _model = widget.viewModel;
    _nameController = TextEditingController(text: _model.profile?.name ?? '');
    _nameController.addListener(_onDraftChanged);
    if (_model.profile == null) {
      // Deep link without a prior confirmed read: load and seed the field.
      unawaited(_reload());
    } else if (_model.failure != null && !_model.avatarLoadFailed) {
      // Clear stale edit/validation errors left in the shared view-model
      // from a previous visit while preserving active avatar-load failures.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_model.failure != null && !_model.avatarLoadFailed) {
          _model.clearFailure();
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onDraftChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _onDraftChanged() {
    if (_isSeeding) return;
    if (_showSavedConfirmation) {
      setState(() => _showSavedConfirmation = false);
    }
    if (_model.failure is InvalidNameFailure) {
      _model.clearFailure();
    }
  }

  /// Copies the confirmed name into the field. Only called from event
  /// handlers or after a load settles, never during build.
  void _seedNameField() {
    final confirmed = _model.profile?.name;
    if (confirmed == null || confirmed == _nameController.text) return;
    _isSeeding = true;
    try {
      _nameController
        ..text = confirmed
        ..selection = TextSelection.collapsed(offset: confirmed.length);
    } finally {
      _isSeeding = false;
    }
  }

  Future<void> _reload() async {
    if (_showSavedConfirmation) {
      setState(() => _showSavedConfirmation = false);
    }
    await _model.load();
    if (!mounted) return;
    _seedNameField();
  }

  Future<void> _saveChanges() async {
    if (_showSavedConfirmation) {
      setState(() => _showSavedConfirmation = false);
    }
    final saved = await _model.saveName(_nameController.text);
    if (!mounted) return;
    // Success shows the trimmed confirmed name and a confirmation banner;
    // a conflict shows the latest server data so the draft can be reviewed.
    // Any other failure keeps the draft open for correction.
    if (saved) {
      _seedNameField();
      setState(() => _showSavedConfirmation = true);
    } else if (_model.failure is ConflictFailure) {
      _seedNameField();
    }
  }

  Future<void> _showPhotoActions() async {
    if (_showSavedConfirmation) {
      setState(() => _showSavedConfirmation = false);
    }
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
      builder: (_) => EditProfileView(
        profile: _model.profile,
        avatarBytes: _model.avatarBytes,
        avatarRevision: _model.avatarRevision,
        isBusy: _model.isBusy,
        isSavingName: _model.isSavingName,
        isUpdatingPhoto: _model.isChangingPhoto || _model.isRemovingPhoto,
        canRetryAvatar: _model.avatarLoadFailed,
        showSavedConfirmation: _showSavedConfirmation,
        failure: _model.failure,
        nameController: _nameController,
        onChangePhoto: () => unawaited(_showPhotoActions()),
        onSaveChanges: () => unawaited(_saveChanges()),
        onRetry: () => unawaited(_reload()),
      ),
    );
  }
}
