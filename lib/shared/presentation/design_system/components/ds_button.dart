import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Visual variant of [DsButton] matching Doop's `Button` component.
enum DsButtonVariant {
  primary,
  secondary,
  outline,
  text,
  destructive,
  destructiveText,
}

/// Control size of [DsButton] (`sm: 36`, `md: 48`, `lg: 56`).
enum DsButtonSize { sm, md, lg }

/// Unified mobile button consuming [DsColorTokens], [DsTypographyTokens] and
/// [DsLayoutTokens] with no hardcoded colors or radii.
class DsButton extends StatelessWidget {
  const DsButton({
    required this.label,
    required this.onPressed,
    this.variant = DsButtonVariant.primary,
    this.size = DsButtonSize.md,
    this.fullWidth = false,
    this.isLoading = false,
    this.leadingIcon,
    this.trailingIcon,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final DsButtonVariant variant;
  final DsButtonSize size;
  final bool fullWidth;
  final bool isLoading;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool isDisabled = onPressed == null;
    final VoidCallback? effectiveOnPressed = isLoading ? null : onPressed;

    final double minHeight = switch (size) {
      DsButtonSize.sm => layout.controlSm,
      DsButtonSize.md => layout.controlMd,
      DsButtonSize.lg => layout.controlLg,
    };

    final double horizontalPadding = switch (variant) {
      DsButtonVariant.text || DsButtonVariant.destructiveText => DsSpacing.s3,
      _ => switch (size) {
        DsButtonSize.sm => DsSpacing.s4,
        DsButtonSize.md => DsSpacing.s5,
        DsButtonSize.lg => DsSpacing.s6,
      },
    };

    final TextStyle textStyle = size == DsButtonSize.sm
        ? typography.labelMd
        : typography.labelLg;

    final Color backgroundColor = switch (variant) {
      DsButtonVariant.primary => colors.primary,
      DsButtonVariant.secondary => colors.surfaceSubtle,
      DsButtonVariant.outline => colors.surface,
      DsButtonVariant.text ||
      DsButtonVariant.destructiveText => Colors.transparent,
      DsButtonVariant.destructive => colors.error,
    };

    final Color foregroundColor = switch (variant) {
      DsButtonVariant.primary => colors.onPrimary,
      DsButtonVariant.secondary => colors.textPrimary,
      DsButtonVariant.outline => colors.textPrimary,
      DsButtonVariant.text => colors.textPrimary,
      DsButtonVariant.destructive => colors.onError,
      DsButtonVariant.destructiveText => colors.error,
    };

    final Color disabledBackground = switch (variant) {
      DsButtonVariant.outline ||
      DsButtonVariant.text ||
      DsButtonVariant.destructiveText => Colors.transparent,
      _ => colors.disabled,
    };

    final BorderSide side = switch (variant) {
      DsButtonVariant.outline => BorderSide(
        color: isDisabled && !isLoading ? colors.divider : colors.border,
        width: layout.borderDefault,
      ),
      _ => BorderSide.none,
    };

    final Color effectiveForeground = isDisabled && !isLoading
        ? colors.textDisabled
        : foregroundColor;

    final Color effectiveBackground = isDisabled && !isLoading
        ? disabledBackground
        : backgroundColor;

    final ButtonStyle style = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll<Color>(effectiveBackground),
      foregroundColor: WidgetStatePropertyAll<Color>(effectiveForeground),
      overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.pressed)) {
          return foregroundColor.withValues(alpha: DsOpacity.statePressed);
        }
        if (states.contains(WidgetState.hovered)) {
          return foregroundColor.withValues(alpha: DsOpacity.stateHover);
        }
        return null;
      }),
      elevation: const WidgetStatePropertyAll<double>(0),
      shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStatePropertyAll<Size>(
        Size(fullWidth ? double.infinity : 0, minHeight),
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: layout.controlBorderRadius,
          side: side,
        ),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle>(textStyle),
    );

    final Widget content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: DsSizes.iconXs,
            height: DsSizes.iconXs,
            child: CircularProgressIndicator(
              strokeWidth: 1.75,
              color: effectiveForeground,
            ),
          ),
          SizedBox(width: layout.gapSm),
        ] else if (leadingIcon != null) ...[
          Icon(leadingIcon, size: 17, color: effectiveForeground),
          SizedBox(width: layout.gapSm),
        ],
        Flexible(
          child: Opacity(
            opacity: isLoading ? 0.85 : 1.0,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (!isLoading && trailingIcon != null) ...[
          SizedBox(width: layout.gapSm),
          Icon(trailingIcon, size: 17, color: effectiveForeground),
        ],
      ],
    );

    final Widget button = switch (variant) {
      DsButtonVariant.outline => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: content,
      ),
      DsButtonVariant.text || DsButtonVariant.destructiveText => TextButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: content,
      ),
      DsButtonVariant.primary ||
      DsButtonVariant.secondary ||
      DsButtonVariant.destructive => ElevatedButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: content,
      ),
    };

    return Semantics(
      button: true,
      enabled: !isDisabled && !isLoading,
      label: semanticLabel,
      child: fullWidth
          ? SizedBox(width: double.infinity, child: button)
          : button,
    );
  }
}
