import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';

/// Semantic tone of an [AppDialog], resolved from the active [ThemeData].
enum AppDialogTone { info, success, destructive }

/// Reusable modal dialog matching the central [AppTheme] in light and dark
/// modes: circular tone icon, centered heading, body text and full-width
/// actions.
class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.tone,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.icon,
    super.key,
  });

  final AppDialogTone tone;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = switch (tone) {
      AppDialogTone.info => colors.primary,
      AppDialogTone.success => colors.tertiary,
      AppDialogTone.destructive => colors.error,
    };
    final onAccent = switch (tone) {
      AppDialogTone.destructive => colors.onError,
      AppDialogTone.info =>
        isDark ? colors.surfaceContainerLowest : colors.onPrimary,
      AppDialogTone.success =>
        isDark ? colors.surfaceContainerLowest : colors.onPrimary,
    };
    final resolvedIcon =
        icon ??
        switch (tone) {
          AppDialogTone.info => Icons.info_rounded,
          AppDialogTone.success => Icons.check_rounded,
          AppDialogTone.destructive => Icons.warning_rounded,
        };
    final primaryStyle = FilledButton.styleFrom(
      backgroundColor: accent,
      foregroundColor: onAccent,
      minimumSize: const Size.fromHeight(AppLayout.actionHeight),
    );
    return Dialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppLayout.xxl),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppLayout.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.formWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppLayout.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(resolvedIcon, color: onAccent, size: 30),
                ),
              ),
              const SizedBox(height: AppLayout.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppLayout.md),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppLayout.xxl),
              FilledButton(
                onPressed: onPrimary,
                style: primaryStyle,
                child: Text(primaryLabel),
              ),
              if (secondaryLabel != null) ...[
                const SizedBox(height: AppLayout.sm),
                TextButton(
                  onPressed: onSecondary,
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppLayout.actionHeight),
                  ),
                  child: Text(secondaryLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a blocking notice dialog (e.g. success or required acknowledgment).
Future<void> showAppNoticeDialog(
  BuildContext context, {
  required AppDialogTone tone,
  required String title,
  required String message,
  required String confirmLabel,
  IconData? icon,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (dialogContext) => AppDialog(
    tone: tone,
    icon: icon,
    title: title,
    message: message,
    primaryLabel: confirmLabel,
    onPrimary: () => Navigator.of(dialogContext).pop(),
  ),
);

/// Shows a blocking confirmation dialog returning `true` only when confirmed.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required AppDialogTone tone,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AppDialog(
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
