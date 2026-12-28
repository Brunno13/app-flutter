import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Opens the standardized `minAppVersion` update-required dialog matching
/// Doop frame `AZYaQ9cA6A` (`App · Menu — Atualização Necessária`).
///
/// When [updateLabel] and [onUpdate] are provided, shows a two-button dialog
/// (`secondaryLabel` + `updateLabel`). Otherwise shows a single full-width
/// [acknowledgeLabel] button.
Future<void> showFeatureUpdateRequiredDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String acknowledgeLabel,
  String? cancelLabel,
  String? updateLabel,
  VoidCallback? onUpdate,
}) async {
  final hasStoreAction =
      updateLabel != null && cancelLabel != null && onUpdate != null;
  await showDialog<void>(
    context: context,
    barrierColor: context.dsColors.scrim,
    builder: (dialogContext) => DsDialog(
      tone: DsDialogTone.info,
      icon: Icons.system_update_outlined,
      title: title,
      message: message,
      primaryLabel: hasStoreAction ? updateLabel : acknowledgeLabel,
      secondaryLabel: hasStoreAction ? cancelLabel : null,
      onSecondary: hasStoreAction
          ? () => Navigator.of(dialogContext).pop()
          : null,
      onPrimary: () {
        Navigator.of(dialogContext).pop();
        if (hasStoreAction) onUpdate();
      },
    ),
  );
}

/// Opens the standardized single-action `info` dialog for transient `403`
/// feature access/disabled errors matching Doop frame `YbNFRViI-t`
/// (`App · Menu — Acesso Indisponível`).
Future<void> showFeatureUnavailableDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String acknowledgeLabel,
}) async {
  await showDialog<void>(
    context: context,
    barrierColor: context.dsColors.scrim,
    builder: (dialogContext) => DsDialog(
      tone: DsDialogTone.info,
      title: title,
      message: message,
      primaryLabel: acknowledgeLabel,
      onPrimary: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

/// Shared message for a module whose availability changed during opening.
Future<void> showFeatureAccessFailure(
  BuildContext context, {
  required bool disabled,
}) {
  final l10n = AppLocalizations.of(context)!;
  return showFeatureUnavailableDialog(
    context,
    title: disabled ? l10n.featureDisabledTitle : l10n.featureAccessDeniedTitle,
    message: disabled
        ? l10n.featureDisabledMessage
        : l10n.featureAccessDeniedMessage,
    acknowledgeLabel: l10n.featureDialogAcknowledge,
  );
}
