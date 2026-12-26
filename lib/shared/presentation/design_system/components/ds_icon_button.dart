import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Visual variant of [DsIconButton] matching Doop's `IconButton` component.
enum DsIconButtonVariant { standard, tonal, filled, outline, destructive }

/// Control size of [DsIconButton] (`sm: 36`, `md: 48`, `lg: 56`).
///
/// The hit target always expands to at least `48dp` (`DsLayoutTokens.touchTarget`)
/// for WCAG / Android / iOS accessibility compliance.
enum DsIconButtonSize { sm, md, lg }

/// Icon-only action button requiring an accessible [semanticLabel].
class DsIconButton extends StatelessWidget {
  const DsIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = DsIconButtonVariant.standard,
    this.size = DsIconButtonSize.md,
    this.isSelected = false,
    this.isLoading = false,
    this.tooltip,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final DsIconButtonVariant variant;
  final DsIconButtonSize size;
  final bool isSelected;
  final bool isLoading;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final layout = context.dsLayout;

    final bool isDisabled = onPressed == null;
    final VoidCallback? effectiveOnPressed = isLoading ? null : onPressed;

    final double boxSize = switch (size) {
      DsIconButtonSize.sm => layout.controlSm,
      DsIconButtonSize.md => layout.controlMd,
      DsIconButtonSize.lg => layout.controlLg,
    };

    final double iconSize = switch (size) {
      DsIconButtonSize.sm => DsSizes.iconCompact,
      DsIconButtonSize.md => DsSizes.iconSm,
      DsIconButtonSize.lg => DsSizes.bottomNavIcon,
    };

    Color background;
    Color foreground;
    BorderSide side = BorderSide.none;

    if (isDisabled && !isLoading) {
      foreground = colors.textDisabled;
      background = switch (variant) {
        DsIconButtonVariant.standard ||
        DsIconButtonVariant.destructive ||
        DsIconButtonVariant.outline => Colors.transparent,
        _ => colors.disabled,
      };
      if (variant == DsIconButtonVariant.outline) {
        side = BorderSide(color: colors.divider, width: layout.borderDefault);
      }
    } else if (isSelected) {
      background = colors.selected;
      foreground = colors.onSelected;
    } else {
      switch (variant) {
        case DsIconButtonVariant.standard:
          background = Colors.transparent;
          foreground = colors.textPrimary;
        case DsIconButtonVariant.tonal:
          background = colors.surfaceSubtle;
          foreground = colors.textPrimary;
        case DsIconButtonVariant.filled:
          background = colors.primary;
          foreground = colors.onPrimary;
        case DsIconButtonVariant.outline:
          background = colors.surface;
          foreground = colors.textPrimary;
          side = BorderSide(color: colors.border, width: layout.borderDefault);
        case DsIconButtonVariant.destructive:
          background = Colors.transparent;
          foreground = colors.error;
      }
    }

    final Widget glyph = isLoading
        ? SizedBox(
            width: DsSizes.iconXs,
            height: DsSizes.iconXs,
            child: CircularProgressIndicator(
              strokeWidth: 1.75,
              color: foreground,
            ),
          )
        : Icon(icon, size: iconSize, color: foreground);

    final Widget interactive = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: layout.touchTarget,
        minHeight: layout.touchTarget,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: layout.controlBorderRadius,
            side: side,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: effectiveOnPressed,
            splashColor: foreground.withValues(alpha: DsOpacity.statePressed),
            highlightColor: foreground.withValues(
              alpha: DsOpacity.statePressed,
            ),
            hoverColor: foreground.withValues(alpha: DsOpacity.stateHover),
            child: SizedBox(
              width: boxSize,
              height: boxSize,
              child: Center(child: glyph),
            ),
          ),
        ),
      ),
    );

    final Widget labeled = Semantics(
      button: true,
      enabled: !isDisabled && !isLoading,
      selected: isSelected,
      label: semanticLabel,
      excludeSemantics: true,
      child: interactive,
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: labeled);
    }
    return labeled;
  }
}
