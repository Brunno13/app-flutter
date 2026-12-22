import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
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
/// All failure, validation, loading and retry guidance for the display
/// name and the avatar lives here; the profile screen renders silent
/// fallbacks instead. The name draft belongs to the page, which seeds and
/// refreshes [nameController] from the confirmed state.
class EditProfileView extends StatelessWidget {
  const EditProfileView({
    required this.profile,
    required this.avatarBytes,
    required this.avatarRevision,
    required this.isBusy,
    required this.isSavingName,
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
  final ProfileFailure? failure;
  final TextEditingController nameController;
  final VoidCallback onChangePhoto;
  final VoidCallback onSaveChanges;
  final VoidCallback onRetry;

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
                child: Semantics(
                  label: l10n.profileAvatar,
                  child: CircleAvatar(
                    key: ValueKey<int>(avatarRevision),
                    radius: metrics.avatarRadius,
                    backgroundImage: avatarBytes == null
                        ? null
                        : MemoryImage(avatarBytes!),
                    child: avatarBytes == null
                        ? Icon(
                            Icons.person,
                            size: metrics.avatarRadius,
                            color: colors.onSurfaceVariant,
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(height: metrics.gap + AppLayout.xs),
              Center(
                child: FilledButton(
                  onPressed: isBusy ? null : onChangePhoto,
                  child: Text(l10n.profileChangePhoto),
                ),
              ),
              SizedBox(height: metrics.sectionGap),
              Text(
                l10n.editProfileUpdateTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              SizedBox(height: metrics.gap),
              TextField(
                controller: nameController,
                maxLength: ProfileRepository.maxNameLength,
                decoration: InputDecoration(
                  labelText: l10n.profileNameLabel,
                  errorText: isNameError ? failureMessage : null,
                ),
                onSubmitted: isBusy ? null : (_) => onSaveChanges(),
              ),
              if (failure != null && !isNameError)
                AppMessage(failureMessage, error: true),
              SizedBox(height: metrics.gap),
              FilledButton(
                onPressed: isBusy ? null : onSaveChanges,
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
    );
  }
}
