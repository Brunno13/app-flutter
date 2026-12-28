import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Semantic tone of [DsDialog] matching Doop's `Dialog` component.
enum DsDialogTone { neutral, info, destructive }

/// Modal confirmation/notice dialog (`12px` radius, `surfaceRaised` over
/// `scrim`, `maxWidth: 320`) matching Doop's `Dialog` specification.
class DsDialog extends StatelessWidget {
  const DsDialog({
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.tone = DsDialogTone.neutral,
    this.secondaryLabel,
    this.onSecondary,
    this.icon,
    super.key,
  });

  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final DsDialogTone tone;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final Color? badgeBg = switch (tone) {
      DsDialogTone.neutral => null,
      DsDialogTone.info => colors.infoContainer,
      DsDialogTone.destructive => colors.errorContainer,
    };

    final Color? badgeFg = switch (tone) {
      DsDialogTone.neutral => null,
      DsDialogTone.info => colors.info,
      DsDialogTone.destructive => colors.error,
    };

    final IconData? resolvedIcon =
        icon ??
        switch (tone) {
          DsDialogTone.neutral => null,
          DsDialogTone.info => Icons.info_outline,
          DsDialogTone.destructive => Icons.warning_amber_rounded,
        };

    final DsButtonVariant primaryVariant = tone == DsDialogTone.destructive
        ? DsButtonVariant.destructive
        : DsButtonVariant.primary;

    return Dialog(
      backgroundColor: colors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.all(layout.insetLg),
      shape: RoundedRectangleBorder(
        borderRadius: layout.containerBorderRadius,
        side: BorderSide(color: colors.divider, width: layout.borderDefault),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            tone == DsDialogTone.info ? DsSpacing.s5 : DsSpacing.s6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (resolvedIcon != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: badgeBg ?? colors.surfaceSubtle,
                      borderRadius: layout.controlBorderRadius,
                    ),
                    child: Icon(
                      resolvedIcon,
                      size: DsSizes.iconSm,
                      color: badgeFg ?? colors.textPrimary,
                    ),
                  ),
                ),
                SizedBox(height: layout.gapLg),
              ],
              Text(
                title,
                style: typography.titleLg.copyWith(color: colors.textPrimary),
              ),
              SizedBox(height: layout.gapSm),
              Text(
                message,
                style: typography.bodySm.copyWith(color: colors.textSecondary),
              ),
              SizedBox(height: layout.gapXl),
              if (secondaryLabel != null)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final actionWidth =
                        (constraints.maxWidth - layout.gapMd) / 2;
                    return OverflowBar(
                      spacing: layout.gapMd,
                      overflowSpacing: layout.gapSm,
                      overflowAlignment: OverflowBarAlignment.end,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(minWidth: actionWidth),
                          child: DsButton(
                            label: secondaryLabel!,
                            variant: DsButtonVariant.secondary,
                            onPressed: onSecondary,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(minWidth: actionWidth),
                          child: DsButton(
                            label: primaryLabel,
                            variant: primaryVariant,
                            onPressed: onPrimary,
                          ),
                        ),
                      ],
                    );
                  },
                )
              else
                DsButton(
                  label: primaryLabel,
                  variant: primaryVariant,
                  fullWidth: true,
                  onPressed: onPrimary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a confirmation [DsDialog] over `--color-scrim`, returning `true`
/// only when confirmed.
Future<bool> showDsConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  DsDialogTone tone = DsDialogTone.neutral,
  IconData? icon,
  bool barrierDismissible = true,
}) async {
  final colors = context.dsColors;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: colors.scrim,
    builder: (dialogContext) => DsDialog(
      tone: tone,
      icon: icon,
      title: title,
      message: message,
      primaryLabel: confirmLabel,
      onPrimary: () => Navigator.of(dialogContext).pop(true),
      secondaryLabel: cancelLabel,
      onSecondary: () => Navigator.of(dialogContext).pop(false),
    ),
  );
  return result ?? false;
}
