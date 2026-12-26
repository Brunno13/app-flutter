import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Semantic tone of [DsSnackbar] matching Doop's `Snackbar` component.
enum DsSnackbarTone { neutral, success, warning, error }

/// Transient mobile snackbar content (`8px` radius, `surfaceInverse` /
/// `textInverse`) with optional semantic icon and single action.
class DsSnackbarContent extends StatelessWidget {
  const DsSnackbarContent({
    required this.message,
    this.tone = DsSnackbarTone.neutral,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String message;
  final DsSnackbarTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final IconData? icon = switch (tone) {
      DsSnackbarTone.neutral => null,
      DsSnackbarTone.success => Icons.check_circle_outline,
      DsSnackbarTone.warning => Icons.warning_amber_rounded,
      DsSnackbarTone.error => Icons.cancel_outlined,
    };

    final Color iconColor = switch (tone) {
      DsSnackbarTone.neutral => colors.textInverse,
      DsSnackbarTone.success => colors.successInverse,
      DsSnackbarTone.warning => colors.warningInverse,
      DsSnackbarTone.error => colors.errorInverse,
    };

    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: DsSizes.iconCompact, color: iconColor),
          SizedBox(width: layout.gapSm),
        ],
        Expanded(
          child: Text(
            message,
            style: typography.bodySm.copyWith(color: colors.textInverse),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          SizedBox(width: layout.gapMd),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: colors.primaryInverse,
              padding: const EdgeInsets.symmetric(horizontal: DsSpacing.s2),
              minimumSize: const Size(0, 36),
            ),
            child: Text(
              actionLabel!,
              style: typography.labelMd.copyWith(
                color: colors.primaryInverse,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Builds a Material [SnackBar] styled with [DsColorTokens] and Doop durations
/// (`4s` default, `8s` when an action is provided).
SnackBar buildDsSnackBar(
  BuildContext context, {
  required String message,
  DsSnackbarTone tone = DsSnackbarTone.neutral,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final colors = context.dsColors;
  final layout = context.dsLayout;
  final hasAction = actionLabel != null && onAction != null;
  return SnackBar(
    backgroundColor: colors.surfaceInverse,
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: layout.controlBorderRadius),
    duration: Duration(seconds: hasAction ? 8 : 4),
    content: DsSnackbarContent(
      message: message,
      tone: tone,
      actionLabel: actionLabel,
      onAction: () {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
        onAction?.call();
      },
    ),
  );
}

/// Displays a [DsSnackbarContent] via [ScaffoldMessenger], clearing any
/// previous snackbar so notifications never stack.
void showDsSnackBar(
  BuildContext context, {
  required String message,
  DsSnackbarTone tone = DsSnackbarTone.neutral,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      buildDsSnackBar(
        context,
        message: message,
        tone: tone,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
}
