import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Visual state of [DsFeatureWidgetCard] matching Doop's `FeatureWidgetCard`
/// (`caol7kgsjx`, rev 2).
enum DsFeatureWidgetState { standard, loading, error }

/// Standardized Home summary widget container (`12px` radius, `1px` divider
/// border, `14px × 16px` padding, feature header with icon, title and optional
/// action chevron, open [body] slot, and built-in isolated loading/error
/// states).
class DsFeatureWidgetCard extends StatelessWidget {
  const DsFeatureWidgetCard({
    required this.title,
    this.icon = Icons.widgets_outlined,
    this.state = DsFeatureWidgetState.standard,
    this.actionLabel,
    this.onAction,
    this.body,
    this.errorMessage,
    this.retryLabel,
    this.onRetry,
    this.isRetrying = false,
    this.loadingLabel,
    super.key,
  });

  final String title;
  final IconData icon;
  final DsFeatureWidgetState state;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? body;
  final String? errorMessage;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final bool isRetrying;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    Widget content;
    if (state == DsFeatureWidgetState.loading) {
      content = Semantics(
        label: loadingLabel,
        liveRegion: loadingLabel != null,
        child: const _FeatureWidgetSkeleton(),
      );
    } else {
      final header = LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  DsIconBox(icon: icon, size: DsIconBoxSize.xs),
                  SizedBox(width: layout.gapSm),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.labelMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (state == DsFeatureWidgetState.standard &&
                actionLabel != null &&
                actionLabel!.isNotEmpty &&
                onAction != null) ...[
              SizedBox(width: layout.gapSm),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.45,
                ),
                child: DsLink.compact(
                  label: actionLabel!,
                  onTap: onAction,
                  foreground: colors.textSecondary,
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      );

      final Widget? slotBody = body;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          if (state == DsFeatureWidgetState.error) ...[
            SizedBox(height: layout.gapMd),
            _FeatureWidgetErrorBanner(
              message: errorMessage ?? '',
              retryLabel: retryLabel ?? '',
              onRetry: isRetrying ? null : onRetry,
              isRetrying: isRetrying,
            ),
          ] else if (slotBody != null) ...[
            SizedBox(height: layout.gapMd),
            slotBody,
          ],
        ],
      );
    }

    return DsCard(
      padding: EdgeInsets.symmetric(horizontal: layout.insetLg, vertical: 14),
      child: content,
    );
  }
}

class _FeatureWidgetSkeleton extends StatelessWidget {
  const _FeatureWidgetSkeleton();

  @override
  Widget build(BuildContext context) {
    final layout = context.dsLayout;

    Widget bar({double? width, required double height, BorderRadius? radius}) =>
        DsSkeleton(
          width: width,
          height: height,
          variant: DsSkeletonVariant.rect,
          useDividerColor: true,
          borderRadius: radius ?? BorderRadius.circular(DsRadius.xs),
        );

    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  bar(
                    width: DsSizes.iconBoxXs,
                    height: DsSizes.iconBoxXs,
                    radius: layout.controlBorderRadius,
                  ),
                  SizedBox(width: layout.gapSm),
                  bar(width: 112, height: 14),
                ],
              ),
              bar(width: 48, height: 12),
            ],
          ),
          const SizedBox(height: 12),
          FractionallySizedBox(widthFactor: 0.68, child: bar(height: 14)),
          const SizedBox(height: 10),
          FractionallySizedBox(widthFactor: 0.90, child: bar(height: 12)),
        ],
      ),
    );
  }
}

class _FeatureWidgetErrorBanner extends StatelessWidget {
  const _FeatureWidgetErrorBanner({
    required this.message,
    required this.retryLabel,
    required this.isRetrying,
    this.onRetry,
  });

  final String message;
  final String retryLabel;
  final bool isRetrying;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: layout.controlBorderRadius,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cancel_outlined,
            size: DsSizes.iconXs,
            color: colors.error,
          ),
          SizedBox(width: layout.gapSm),
          Expanded(
            child: Text(
              message,
              style: typography.caption.copyWith(
                color: colors.onErrorContainer,
                height: 17 / 12,
              ),
            ),
          ),
          if (retryLabel.isNotEmpty) ...[
            SizedBox(width: layout.gapSm),
            Flexible(
              child: DsLink.compact(
                label: retryLabel,
                onTap: onRetry,
                foreground: colors.error,
                leading: isRetrying
                    ? const DsLoadingIndicator(
                        size: DsLoadingSize.sm,
                        tone: DsLoadingTone.neutral,
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: 14,
                        color: colors.error,
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
