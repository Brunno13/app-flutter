import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Maps a profile failure onto the localized guidance string. Null maps to
/// the empty string so callers can gate on it.
String describeProfileFailure(AppLocalizations l10n, ProfileFailure? failure) {
  return switch (failure) {
    null => '',
    InvalidNameFailure() => l10n.profileNameInvalid,
    InvalidImageFailure() => l10n.profileImageInvalid,
    ImageTooLargeFailure() => l10n.profileImageTooLarge,
    ConflictFailure() => l10n.profileConflict,
    UnauthorizedFailure() => l10n.profileSessionExpired,
    SessionRenewedRetryFailure() => l10n.profileSessionRenewedRetry,
    AccountMissingFailure() => l10n.profileAccountMissing,
    StorageUnavailableFailure() => l10n.profileStorageUnavailable,
    ServiceUnavailableFailure() => l10n.profileServiceUnavailable,
    ConnectionFailedFailure() => l10n.profileConnectionFailed,
    TimedOutFailure() => l10n.profileTimedOut,
    CancelledFailure() => l10n.profileCancelled,
    UnexpectedResponseFailure() => l10n.profileUnexpected,
  };
}

/// Edit profile screen view: renders the state passed by its page and
/// forwards actions. It owns no view-model and never imports Data.
///
/// Follows the Doop `Editar dados do perfil` layout with two independent
/// sections (`Foto de perfil` and `Dados pessoais`) over `colors.background`.
class EditProfileView extends StatelessWidget {
  const EditProfileView({
    required this.profile,
    required this.avatarBytes,
    required this.avatarRevision,
    required this.isBusy,
    required this.isSavingName,
    this.isUpdatingPhoto = false,
    this.canRetryAvatar = false,
    this.showSavedConfirmation = false,
    required this.failure,
    required this.nameController,
    required this.onChangePhoto,
    required this.onSaveChanges,
    required this.onRetry,
    super.key,
  });

  final Profile? profile;
  final Uint8List? avatarBytes;

  /// Revision that invalidated [avatarBytes]; keys the avatar so a
  /// bytes-only photo update is reflected.
  final int avatarRevision;
  final bool isBusy;
  final bool isSavingName;
  final bool isUpdatingPhoto;

  /// True when [failure] came from loading the avatar after [profile] was
  /// already confirmed, so a retry button appears beside the guidance.
  final bool canRetryAvatar;

  /// Optional inline confirmation banner for standalone view rendering.
  /// [EditProfilePage] uses [showDsSnackBar] for transient feedback.
  final bool showSavedConfirmation;
  final ProfileFailure? failure;
  final TextEditingController nameController;
  final VoidCallback onChangePhoto;
  final VoidCallback onSaveChanges;
  final VoidCallback onRetry;

  // Keep the counter hidden until approaching the limit for a cleaner form.
  static const int _counterRevealThreshold = 80;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final l10n = AppLocalizations.of(context)!;
    final current = profile;
    final failureMessage = describeProfileFailure(l10n, failure);
    final isNameError = failure is InvalidNameFailure;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: DsAppBar(title: l10n.editProfileTitle),
      body: AppContent(
        narrow: true,
        centered: false,
        builder: (context, metrics) {
          if (current == null) {
            if (failure != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DsAlert(
                    tone: DsAlertTone.error,
                    title: l10n.profileErrorTitle,
                    message: failureMessage,
                  ),
                  const SizedBox(height: DsSpacing.s3),
                  Center(
                    child: DsButton(
                      label: l10n.profileRetry,
                      variant: DsButtonVariant.text,
                      onPressed: isBusy ? null : onRetry,
                    ),
                  ),
                ],
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.s8),
              child: Column(
                children: [
                  const DsLoadingIndicator(),
                  const SizedBox(height: DsSpacing.s3),
                  Text(
                    l10n.profileLoading,
                    textAlign: TextAlign.center,
                    style: typography.bodySm.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DsSectionHeader(title: l10n.editProfilePhotoSection),
              const SizedBox(height: DsSpacing.s3),
              DsCard(
                padding: const EdgeInsets.symmetric(
                  vertical: DsSpacing.s5,
                  horizontal: DsSpacing.s4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    DsAvatar(
                      size: DsAvatarSize.xxl,
                      tone: DsAvatarTone.primary,
                      semanticLabel: l10n.profileAvatar,
                      imageBytes: avatarBytes,
                      imageRevision: avatarRevision,
                      initials: DsAvatar.initialsFrom(current.name),
                      isBusy: isUpdatingPhoto,
                    ),
                    const SizedBox(height: DsSpacing.s3),
                    DsButton(
                      label: l10n.profileChangePhoto,
                      variant: DsButtonVariant.outline,
                      size: DsButtonSize.sm,
                      isLoading: isUpdatingPhoto,
                      onPressed: isBusy ? null : onChangePhoto,
                    ),
                    const SizedBox(height: DsSpacing.s3),
                    Text(
                      l10n.editProfilePhotoHint,
                      textAlign: TextAlign.center,
                      style: typography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    if (failure != null && canRetryAvatar) ...[
                      const SizedBox(height: DsSpacing.s4),
                      DsAlert(
                        tone: DsAlertTone.error,
                        title: l10n.profileErrorTitle,
                        message: failureMessage,
                      ),
                      const SizedBox(height: DsSpacing.s2),
                      DsButton(
                        label: l10n.profileRetry,
                        variant: DsButtonVariant.text,
                        size: DsButtonSize.sm,
                        onPressed: isBusy ? null : onRetry,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.s6),
              DsSectionHeader(title: l10n.editProfilePersonalDataSection),
              const SizedBox(height: DsSpacing.s3),
              DsCard(
                child: ListenableBuilder(
                  listenable: nameController,
                  builder: (context, _) {
                    final hasChanges =
                        nameController.text.trim() != current.name;
                    final canSave = !isBusy && hasChanges;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DsTextInput(
                          label: l10n.profileNameLabel,
                          controller: nameController,
                          enabled: !isBusy,
                          showClear: true,
                          clearTooltip: l10n.actionClear,
                          maxLength: ProfileRepository.maxNameLength,
                          counterRevealThreshold: _counterRevealThreshold,
                          helperText: l10n.editProfileNameHelper,
                          errorText: isNameError ? failureMessage : null,
                          textInputAction: TextInputAction.done,
                          onSubmitted: canSave ? (_) => onSaveChanges() : null,
                        ),
                        if (failure != null &&
                            !isNameError &&
                            !canRetryAvatar) ...[
                          const SizedBox(height: DsSpacing.s4),
                          DsAlert(
                            tone: DsAlertTone.error,
                            title: l10n.profileErrorTitle,
                            message: failureMessage,
                          ),
                        ] else if (showSavedConfirmation &&
                            failure == null) ...[
                          const SizedBox(height: DsSpacing.s4),
                          DsAlert(
                            tone: DsAlertTone.success,
                            title: l10n.editProfilePersonalDataSection,
                            message: l10n.editProfileSaved,
                          ),
                        ],
                        const SizedBox(height: DsSpacing.s4),
                        DsButton(
                          label: isSavingName
                              ? l10n.profileSavingName
                              : l10n.editProfileSaveChanges,
                          variant: DsButtonVariant.primary,
                          fullWidth: true,
                          isLoading: isSavingName,
                          onPressed: canSave ? onSaveChanges : null,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
