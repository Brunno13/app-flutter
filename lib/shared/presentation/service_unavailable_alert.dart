import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Builds the standardized Doop `Alert` (`tone: error`) shown across screens
/// when the backend service is unreachable, times out, or fails to respond.
///
/// Always displays the unified localized title and guidance message, places
/// the optional underlined `Try again` action inside the error container, and
/// exposes the compact `×` dismiss button when [onDismiss] is provided.
Widget buildServiceUnavailableAlert(
  BuildContext context, {
  VoidCallback? onRetry,
  VoidCallback? onDismiss,
}) {
  final l10n = AppLocalizations.of(context)!;
  return DsAlert(
    tone: DsAlertTone.error,
    title: l10n.serviceUnavailableTitle,
    message: l10n.serviceUnavailableMessage,
    actionLabel: onRetry != null ? l10n.actionTryAgain : null,
    onAction: onRetry,
    onDismiss: onDismiss,
    dismissTooltip: l10n.actionClose,
  );
}
