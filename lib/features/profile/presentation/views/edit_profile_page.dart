import 'dart:async';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_picker.dart';
import 'package:app_flutter/features/profile/presentation/viewmodels/profile_view_model.dart';
import 'package:app_flutter/features/profile/presentation/views/edit_profile_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:mobx/mobx.dart';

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

enum _EditProfileRetryAction { reload, saveName, changePhoto, removePhoto }

class _EditProfilePageState extends State<EditProfilePage> {
  late final ProfileViewModel _model;
  late final TextEditingController _nameController;
  ReactionDisposer? _profileNameReaction;
  bool _isSeeding = false;
  bool _hasUserEditedName = false;
  _EditProfileRetryAction _lastFailedAction = _EditProfileRetryAction.reload;
  AvatarImageOrigin? _lastPhotoOrigin;

  @override
  void initState() {
    super.initState();
    _model = widget.viewModel;
    _nameController = TextEditingController(text: _model.profile?.name ?? '');
    _nameController.addListener(_onDraftChanged);
    _profileNameReaction = reaction<String?>((_) => _model.profile?.name, (_) {
      if (mounted && !_hasUserEditedName) {
        _seedNameField();
      }
    });
    if (_model.profile == null) {
      // Deep link without a prior confirmed read: load and seed the field.
      unawaited(_reload());
    } else if (!_model.isServerConfirmed) {
      // Cached profile exists from ObjectBox, but live connectivity has not
      // been confirmed yet. Reuse an in-flight verification or existing
      // service-unavailable failure, or start a live check so write controls
      // stay locked until the server confirms.
      if (!_model.isLoading &&
          !isProfileServiceUnavailableFailure(_model.failure)) {
        unawaited(_reload());
      }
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
    _profileNameReaction?.call();
    _profileNameReaction = null;
    _nameController.removeListener(_onDraftChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _onDraftChanged() {
    if (_isSeeding) return;
    _hasUserEditedName = true;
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
      _hasUserEditedName = false;
    } finally {
      _isSeeding = false;
    }
  }

  Future<void> _reload() async {
    _lastFailedAction = _EditProfileRetryAction.reload;
    await _model.load();
    if (!mounted || _hasUserEditedName) return;
    _seedNameField();
  }

  Future<void> _saveChanges() async {
    final saved = await _model.saveName(_nameController.text);
    if (!mounted) return;
    // Success shows the trimmed confirmed name and a snackbar confirmation;
    // a conflict shows the latest server data so the draft can be reviewed.
    // Any other failure keeps the draft open for correction.
    if (saved) {
      _lastFailedAction = _EditProfileRetryAction.reload;
      _seedNameField();
      final l10n = AppLocalizations.of(context)!;
      showDsSnackBar(
        context,
        message: l10n.editProfileSaved,
        tone: DsSnackbarTone.success,
      );
    } else if (_model.failure is ConflictFailure) {
      _lastFailedAction = _EditProfileRetryAction.reload;
      _seedNameField();
    } else if (_model.failure != null &&
        _model.failure is! InvalidNameFailure) {
      _lastFailedAction = _EditProfileRetryAction.saveName;
    }
  }

  Future<void> _handleChangePhoto(AvatarImageOrigin origin) async {
    final beforeRevision = _model.avatarRevision;
    await _model.changePhoto(origin);
    if (!mounted) return;
    if (_model.avatarRevision != beforeRevision && _model.failure == null) {
      _lastFailedAction = _EditProfileRetryAction.reload;
      final l10n = AppLocalizations.of(context)!;
      showDsSnackBar(
        context,
        message: l10n.editProfilePhotoUpdated,
        tone: DsSnackbarTone.success,
      );
    } else if (_model.failure != null) {
      _lastFailedAction = _EditProfileRetryAction.changePhoto;
      _lastPhotoOrigin = origin;
    }
  }

  Future<void> _handleRemovePhoto() async {
    final beforeRevision = _model.avatarRevision;
    await _model.removePhoto();
    if (!mounted) return;
    if (_model.avatarRevision != beforeRevision && _model.failure == null) {
      _lastFailedAction = _EditProfileRetryAction.reload;
      final l10n = AppLocalizations.of(context)!;
      showDsSnackBar(
        context,
        message: l10n.editProfilePhotoRemoved,
        tone: DsSnackbarTone.success,
      );
    } else if (_model.failure != null) {
      _lastFailedAction = _EditProfileRetryAction.removePhoto;
    }
  }

  Future<void> _handleRetry() {
    if (_model.profile == null ||
        _model.avatarLoadFailed ||
        _model.failure is ProfileSyncFailure) {
      return _reload();
    }
    return switch (_lastFailedAction) {
      _EditProfileRetryAction.saveName => _saveChanges(),
      _EditProfileRetryAction.changePhoto => _handleChangePhoto(
        _lastPhotoOrigin ?? AvatarImageOrigin.gallery,
      ),
      _EditProfileRetryAction.removePhoto => _handleRemovePhoto(),
      _EditProfileRetryAction.reload => _reload(),
    };
  }

  void _dismissFailure() {
    _lastFailedAction = _EditProfileRetryAction.reload;
    _model.clearFailure();
  }

  Future<void> _showPhotoActions() async {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.dsLayout;
    await showDsBottomSheet<void>(
      context,
      title: l10n.editProfilePhotoSection,
      closeTooltip: l10n.actionClose,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DsListItem(
            title: l10n.profileTakePhoto,
            leading: const DsIconBox(icon: Icons.photo_camera_outlined),
            onTap: () {
              Navigator.pop(context);
              unawaited(_handleChangePhoto(AvatarImageOrigin.camera));
            },
          ),
          DsDivider(
            variant: DsDividerVariant.inset,
            insetIndent: layout.dividerInsetLeading,
          ),
          DsListItem(
            title: l10n.profileChooseFromGallery,
            leading: const DsIconBox(icon: Icons.photo_library_outlined),
            onTap: () {
              Navigator.pop(context);
              unawaited(_handleChangePhoto(AvatarImageOrigin.gallery));
            },
          ),
          if (_model.hasAvatar) ...[
            DsDivider(
              variant: DsDividerVariant.inset,
              insetIndent: layout.dividerInsetLeading,
            ),
            DsListItem(
              title: l10n.profileRemovePhoto,
              leading: const DsIconBox(
                icon: Icons.delete_outline,
                tone: DsIconBoxTone.error,
              ),
              onTap: () {
                Navigator.pop(context);
                unawaited(_handleRemovePhoto());
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) => EditProfileView(
        profile: _model.profile,
        avatarBytes: _model.avatarBytes,
        avatarRevision: _model.avatarRevision,
        isLoading: _model.isLoading,
        isServerConfirmed: _model.isServerConfirmed,
        isBusy: _model.isBusy,
        isSavingName: _model.isSavingName,
        isUpdatingPhoto: _model.isChangingPhoto || _model.isRemovingPhoto,
        canRetryAvatar: _model.avatarLoadFailed,
        failure: _model.failure,
        nameController: _nameController,
        onChangePhoto: () => unawaited(_showPhotoActions()),
        onSaveChanges: () => unawaited(_saveChanges()),
        onRetry: () => unawaited(_handleRetry()),
        onDismissFailure: _dismissFailure,
      ),
    );
  }
}
