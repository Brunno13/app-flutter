import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_avatar.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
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
/// All failure, validation, loading, confirmation and retry guidance for
/// the display name and the avatar lives here; the profile screen renders
/// silent fallbacks instead. The name draft belongs to the page, which
/// seeds and refreshes [nameController] from the confirmed state.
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

  /// Shows a confirmation message after saving the display name.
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final current = profile;
    final failureMessage = describeProfileFailure(l10n, failure);
    final isNameError = failure is InvalidNameFailure;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editProfileTitle)),
      body: AppContent(
        narrow: true,
        builder: (context, metrics) {
          if (current == null) {
            if (failure != null) {
              // The confirmed read failed: guidance plus the retry action.
              // The form stays hidden because no data is confirmed yet.
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppMessage(failureMessage, error: true),
                  TextButton(
                    onPressed: isBusy ? null : onRetry,
                    child: Text(l10n.profileRetry),
                  ),
                ],
              );
            }
            // First read in flight (or about to start): progress guidance.
            return Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: AppLayout.sm),
                Text(
                  l10n.profileLoading,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: AppAvatar(
                  radius: metrics.avatarRadius,
                  semanticLabel: l10n.profileAvatar,
                  imageBytes: avatarBytes,
                  imageRevision: avatarRevision,
                  isBusy: isUpdatingPhoto,
                  badgeLabel: l10n.profileChangePhoto,
                  onBadgeTap: isBusy ? null : onChangePhoto,
                ),
              ),
              if (failure != null && canRetryAvatar) ...[
                const SizedBox(height: AppLayout.xs),
                AppMessage(failureMessage, error: true),
                Center(
                  child: TextButton(
                    onPressed: isBusy ? null : onRetry,
                    child: Text(l10n.profileRetry),
                  ),
                ),
              ],
              SizedBox(height: metrics.blockGap),
              Text(
                l10n.editProfileUpdateTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              SizedBox(height: metrics.gap),
              ListenableBuilder(
                listenable: nameController,
                builder: (context, _) {
                  final hasChanges = nameController.text.trim() != current.name;
                  final canSave = !isBusy && hasChanges;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: nameController,
                        maxLength: ProfileRepository.maxNameLength,
                        buildCounter:
                            (
                              context, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) {
                              if (maxLength == null ||
                                  (currentLength < _counterRevealThreshold &&
                                      !isNameError)) {
                                return null;
                              }
                              return Text(
                                '$currentLength/$maxLength',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isNameError
                                      ? colors.error
                                      : colors.onSurfaceVariant,
                                ),
                              );
                            },
                        decoration: InputDecoration(
                          labelText: l10n.profileNameLabel,
                          errorText: isNameError ? failureMessage : null,
                        ),
                        onSubmitted: canSave ? (_) => onSaveChanges() : null,
                      ),
                      if (failure != null && !isNameError && !canRetryAvatar)
                        AppMessage(failureMessage, error: true)
                      else if (showSavedConfirmation && failure == null)
                        AppMessage(
                          l10n.editProfileSaved,
                          tone: AppMessageTone.success,
                        ),
                      SizedBox(height: metrics.gap),
                      FilledButton(
                        onPressed: canSave ? onSaveChanges : null,
                        child: Text(
                          isSavingName
                              ? l10n.profileSavingName
                              : l10n.editProfileSaveChanges,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
