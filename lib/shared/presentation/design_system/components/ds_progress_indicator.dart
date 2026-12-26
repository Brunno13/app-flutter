import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Semantic tone of [DsProgressIndicator].
enum DsProgressTone { primary, success, warning, error }

/// Track thickness of [DsProgressIndicator] (`sm: 4`, `md: 6`).
enum DsProgressSize { sm, md }

/// Linear progress indicator supporting determinate (`0.0..1.0`) and
/// indeterminate (`value == null`) modes with optional header label/value.
class DsProgressIndicator extends StatelessWidget {
  const DsProgressIndicator({
    this.value,
    this.tone = DsProgressTone.primary,
    this.size = DsProgressSize.md,
    this.label,
    this.valueText,
    super.key,
  });

  final double? value;
  final DsProgressTone tone;
  final DsProgressSize size;
  final String? label;
  final String? valueText;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final double height = size == DsProgressSize.sm ? 4 : 6;
    final Color fill = switch (tone) {
      DsProgressTone.primary => colors.primary,
      DsProgressTone.success => colors.success,
      DsProgressTone.warning => colors.warning,
      DsProgressTone.error => colors.error,
    };

    final bool hasHeader =
        (label != null && label!.isNotEmpty) ||
        (valueText != null && valueText!.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasHeader) ...[
          Row(
            children: [
              if (label != null && label!.isNotEmpty)
                Expanded(
                  child: Text(
                    label!,
                    style: typography.labelMd.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              if (valueText != null && valueText!.isNotEmpty)
                Text(
                  valueText!,
                  style: typography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
          SizedBox(height: layout.gapSm),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(DsRadius.full),
          child: LinearProgressIndicator(
            value: value?.clamp(0.0, 1.0),
            minHeight: height,
            backgroundColor: colors.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(fill),
          ),
        ),
      ],
    );
  }
}
