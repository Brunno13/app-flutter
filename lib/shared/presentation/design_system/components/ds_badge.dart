import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Semantic tone of [DsBadge] matching Doop's `Badge` component.
enum DsBadgeTone { neutral, primary, success, warning, error, info }

/// Compact status badge (`4px` radius), notification counter, or `8px` dot.
class DsBadge extends StatelessWidget {
  const DsBadge({
    required this.label,
    this.tone = DsBadgeTone.neutral,
    this.showDot = false,
    this.horizontalPadding,
    this.minHeight,
    this.fontWeight,
    this.dotOpacity = 1.0,
    super.key,
  }) : _isPill = false,
       _isCounter = false,
       _isDot = false,
       count = null;

  const DsBadge.pill({
    required this.label,
    this.tone = DsBadgeTone.neutral,
    this.horizontalPadding,
    this.minHeight,
    this.fontWeight,
    super.key,
  }) : _isPill = true,
       _isCounter = false,
       _isDot = false,
       showDot = false,
       dotOpacity = 1.0,
       count = null;

  const DsBadge.counter({required int this.count, super.key})
    : _isPill = false,
      label = '',
      tone = DsBadgeTone.error,
      showDot = false,
      horizontalPadding = null,
      minHeight = null,
      fontWeight = null,
      dotOpacity = 1.0,
      _isCounter = true,
      _isDot = false;

  const DsBadge.dot({this.tone = DsBadgeTone.error, super.key})
    : _isPill = false,
      label = '',
      showDot = false,
      horizontalPadding = null,
      minHeight = null,
      fontWeight = null,
      dotOpacity = 1.0,
      _isCounter = false,
      _isDot = true,
      count = null;

  final String label;
  final DsBadgeTone tone;
  final bool showDot;
  final double? horizontalPadding;
  final double? minHeight;
  final FontWeight? fontWeight;
  final double dotOpacity;
  final bool _isPill;
  final bool _isCounter;
  final bool _isDot;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;

    if (_isDot) {
      final dotColor = switch (tone) {
        DsBadgeTone.neutral => colors.textSecondary,
        DsBadgeTone.primary => colors.primary,
        DsBadgeTone.success => colors.success,
        DsBadgeTone.warning => colors.warning,
        DsBadgeTone.error => colors.error,
        DsBadgeTone.info => colors.info,
      };
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
      );
    }

    if (_isCounter) {
      final value = count ?? 0;
      final text = value > 99 ? '99+' : '$value';
      return Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(DsRadius.full),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: typography.labelSm.copyWith(
            color: colors.onError,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final Color bg = switch (tone) {
      DsBadgeTone.neutral => colors.surfaceSubtle,
      DsBadgeTone.primary => colors.primaryContainer,
      DsBadgeTone.success => colors.successContainer,
      DsBadgeTone.warning => colors.warningContainer,
      DsBadgeTone.error => colors.errorContainer,
      DsBadgeTone.info => colors.infoContainer,
    };

    final Color fg = switch (tone) {
      DsBadgeTone.neutral => colors.textSecondary,
      DsBadgeTone.primary => colors.onPrimaryContainer,
      DsBadgeTone.success => colors.onSuccessContainer,
      DsBadgeTone.warning => colors.onWarningContainer,
      DsBadgeTone.error => colors.onErrorContainer,
      DsBadgeTone.info => colors.onInfoContainer,
    };

    final Color dotColor = switch (tone) {
      DsBadgeTone.neutral => colors.textSecondary,
      DsBadgeTone.primary => colors.primary,
      DsBadgeTone.success => colors.success,
      DsBadgeTone.warning => colors.warning,
      DsBadgeTone.error => colors.error,
      DsBadgeTone.info => colors.info,
    };

    final effectiveMinHeight = minHeight ?? (_isPill ? 22.0 : null);
    return Container(
      constraints: _isPill
          ? BoxConstraints(minWidth: 22, minHeight: effectiveMinHeight ?? 22)
          : effectiveMinHeight != null
          ? BoxConstraints(minHeight: effectiveMinHeight)
          : null,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding ?? DsSpacing.s2,
        vertical: _isPill ? 0 : DsSpacing.half,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(
          _isPill ? DsRadius.full : DsRadius.xs,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotOpacity < 1.0
                    ? dotColor.withValues(alpha: dotOpacity)
                    : dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.labelSm.copyWith(
                color: fg,
                fontWeight: fontWeight ?? FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
