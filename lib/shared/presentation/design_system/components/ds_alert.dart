import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Semantic tone of [DsAlert] matching Doop's `Alert` component.
enum DsAlertTone { info, success, warning, error }

/// Inline mobile alert banner (`12px` radius) with semantic icon, optional
/// title, message, inline action link, and dismiss button.
class DsAlert extends StatelessWidget {
  const DsAlert({
    required this.message,
    this.tone = DsAlertTone.info,
    this.title,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.dismissTooltip,
    super.key,
  });

  final String message;
  final DsAlertTone tone;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final String? dismissTooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final Color bg = switch (tone) {
      DsAlertTone.info => colors.infoContainer,
      DsAlertTone.success => colors.successContainer,
      DsAlertTone.warning => colors.warningContainer,
      DsAlertTone.error => colors.errorContainer,
    };

    final Color fg = switch (tone) {
      DsAlertTone.info => colors.onInfoContainer,
      DsAlertTone.success => colors.onSuccessContainer,
      DsAlertTone.warning => colors.onWarningContainer,
      DsAlertTone.error => colors.onErrorContainer,
    };

    final Color iconColor = switch (tone) {
      DsAlertTone.info => colors.info,
      DsAlertTone.success => colors.success,
      DsAlertTone.warning => colors.warning,
      DsAlertTone.error => colors.error,
    };

    final IconData icon = switch (tone) {
      DsAlertTone.info => Icons.info_outline,
      DsAlertTone.success => Icons.check_circle_outline,
      DsAlertTone.warning => Icons.warning_amber_rounded,
      DsAlertTone.error => Icons.cancel_outlined,
    };

    final effectiveDismissTooltip =
        dismissTooltip ?? MaterialLocalizations.of(context).closeButtonTooltip;

    return Semantics(
      liveRegion: tone == DsAlertTone.error,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: layout.containerBorderRadius,
        ),
        padding: const EdgeInsets.symmetric(
          vertical: DsSpacing.s3,
          horizontal: DsSpacing.s4,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: DsSizes.iconCompact, color: iconColor),
            ),
            SizedBox(width: layout.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null && title!.isNotEmpty) ...[
                    Text(
                      title!,
                      style: typography.labelMd.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: DsSpacing.half),
                  ],
                  Text(
                    message,
                    style: typography.bodySm.copyWith(
                      color: fg.withValues(alpha: 0.9),
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    SizedBox(height: layout.gapSm),
                    Semantics(
                      container: true,
                      button: true,
                      label: actionLabel!,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onAction,
                          borderRadius: BorderRadius.circular(DsRadius.xs),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: DsSpacing.half,
                            ),
                            child: Text(
                              actionLabel!,
                              style: typography.labelMd.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: fg,
                                decorationThickness: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onDismiss != null) ...[
              SizedBox(width: layout.gapMd),
              Semantics(
                container: true,
                button: true,
                label: effectiveDismissTooltip,
                excludeSemantics: true,
                onTap: onDismiss,
                child: Tooltip(
                  message: effectiveDismissTooltip,
                  excludeFromSemantics: true,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onDismiss,
                      borderRadius: BorderRadius.circular(DsRadius.xs),
                      child: SizedBox(
                        width: DsSizes.iconMd,
                        height: DsSizes.iconMd,
                        child: Center(
                          child: Icon(
                            Icons.close,
                            size: 15,
                            color: fg.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
