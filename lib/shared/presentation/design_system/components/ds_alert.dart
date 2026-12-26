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

    return Semantics(
      liveRegion: tone == DsAlertTone.error,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: layout.containerBorderRadius,
        ),
        padding: EdgeInsets.all(layout.insetLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: DsSizes.iconSm, color: iconColor),
            ),
            SizedBox(width: layout.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null && title!.isNotEmpty) ...[
                    Text(title!, style: typography.titleSm.copyWith(color: fg)),
                    SizedBox(height: layout.gapXs),
                  ],
                  Text(message, style: typography.bodySm.copyWith(color: fg)),
                  if (actionLabel != null && onAction != null) ...[
                    SizedBox(height: layout.gapXs),
                    Semantics(
                      button: true,
                      label: actionLabel!,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onAction,
                          borderRadius: BorderRadius.circular(DsRadius.xs),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: layout.touchTargetMin,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: 1,
                              child: Text(
                                actionLabel!,
                                style: typography.labelMd.copyWith(
                                  color: iconColor,
                                  fontWeight: FontWeight.w600,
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
            if (onDismiss != null) ...[
              SizedBox(width: layout.gapXs),
              DsIconButton(
                icon: Icons.close,
                semanticLabel:
                    dismissTooltip ??
                    MaterialLocalizations.of(context).closeButtonTooltip,
                size: DsIconButtonSize.sm,
                onPressed: onDismiss,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
