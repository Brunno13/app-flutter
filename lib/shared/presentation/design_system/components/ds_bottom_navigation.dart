import 'dart:math' as math;

import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Destination descriptor for [DsBottomNavigation].
@immutable
class DsNavDestination {
  const DsNavDestination({
    required this.label,
    this.icon,
    this.selectedIcon,
    this.iconBuilder,
    this.showBadge = false,
  }) : assert(
         icon != null || iconBuilder != null,
         'Either icon or iconBuilder must be provided.',
       );

  final IconData? icon;
  final IconData? selectedIcon;
  final Widget Function(Color color, double size)? iconBuilder;
  final String label;
  final bool showBadge;
}

/// Discreet smartphone bottom navigation bar matching Doop's `BottomNavigation`
/// specification (`padding: 6px 8px 8px`, `48dp` touch items, `3px` icon/label
/// gap, `11px` label, `1px` top divider, OS bottom safe area).
class DsBottomNavigation extends StatelessWidget {
  const DsBottomNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<DsNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final platform = Theme.of(context).platform;
    final isApple =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

    // On iOS devices with a Home Indicator (~34pt), trim the extra vertical
    // slack slightly so the bar stays balanced above the home bar. On Android
    // (including 3-button navigation bars up to ~48dp), preserve the full
    // system inset so items are never obscured by OS controls.
    final double bottomPadding = bottomInset > 0
        ? (isApple
              ? (bottomInset * 0.5).clamp(12.0, 20.0)
              : bottomInset + DsSpacing.s2)
        : DsSpacing.s2;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.divider, width: layout.borderDefault),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(0, 4, 0, bottomPadding),
        child: Row(
          children: [
            for (var i = 0; i < destinations.length; i++)
              Expanded(
                child: _DsNavItem(
                  destination: destinations[i],
                  selected: i == selectedIndex,
                  colors: colors,
                  typography: typography,
                  onTap: () => onSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DsNavItem extends StatelessWidget {
  const _DsNavItem({
    required this.destination,
    required this.selected,
    required this.colors,
    required this.typography,
    required this.onTap,
  });

  final DsNavDestination destination;
  final bool selected;
  final DsColorTokens colors;
  final DsTypographyTokens typography;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = selected ? colors.primary : colors.textSecondary;
    final Widget iconWidget = destination.iconBuilder != null
        ? destination.iconBuilder!(tint, DsSizes.bottomNavIcon)
        : Icon(
            selected
                ? (destination.selectedIcon ?? destination.icon!)
                : destination.icon!,
            size: DsSizes.bottomNavIcon,
            color: tint,
          );

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DsRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: DsSizes.touchTargetMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    iconWidget,
                    if (destination.showBadge)
                      const Positioned(
                        right: -3,
                        top: -2,
                        child: DsBadge.dot(tone: DsBadgeTone.error),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.labelSm.copyWith(
                    fontSize: 11,
                    height: 14 / 11,
                    letterSpacing: 0.1,
                    color: tint,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Vector Home icon matching Doop's `BottomNavigation` SVG (`stroke-width: 1.7`).
class DsNavHomeIcon extends StatelessWidget {
  const DsNavHomeIcon({required this.color, this.size = 22, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _HomeIconPainter(color)),
  );
}

class _HomeIconPainter extends CustomPainter {
  const _HomeIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * sx
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(3 * sx, 10.5 * sy)
      ..lineTo(12 * sx, 3 * sy)
      ..lineTo(21 * sx, 10.5 * sy)
      ..lineTo(21 * sx, 20 * sy)
      ..quadraticBezierTo(21 * sx, 21 * sy, 20 * sx, 21 * sy)
      ..lineTo(14.5 * sx, 21 * sy)
      ..lineTo(14.5 * sx, 14.5 * sy)
      ..lineTo(9.5 * sx, 14.5 * sy)
      ..lineTo(9.5 * sx, 21 * sy)
      ..lineTo(4 * sx, 21 * sy)
      ..quadraticBezierTo(3 * sx, 21 * sy, 3 * sx, 20 * sy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HomeIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Vector Profile icon matching Doop's `BottomNavigation` SVG (`stroke-width: 1.7`).
class DsNavProfileIcon extends StatelessWidget {
  const DsNavProfileIcon({required this.color, this.size = 22, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _ProfileIconPainter(color)),
  );
}

class _ProfileIconPainter extends CustomPainter {
  const _ProfileIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * sx
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(Offset(12 * sx, 8 * sy), 4 * sx, paint);
    final arcRect = Rect.fromCircle(
      center: Offset(12 * sx, 20 * sy),
      radius: 7 * sx,
    );
    canvas.drawArc(arcRect, math.pi, math.pi, false, paint);
  }

  @override
  bool shouldRepaint(_ProfileIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Vector 2x2 grid Menu icon matching Doop's `BottomNavigation` SVG
/// (`icon-2="grid"`, `stroke-width: 1.7`).
class DsNavMenuIcon extends StatelessWidget {
  const DsNavMenuIcon({required this.color, this.size = 22, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MenuIconPainter(color)),
  );
}

class _MenuIconPainter extends CustomPainter {
  const _MenuIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * sx
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final r = Radius.circular(1.8 * sx);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3.5 * sx, 3.5 * sy, 7 * sx, 7 * sy),
        r,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(13.5 * sx, 3.5 * sy, 7 * sx, 7 * sy),
        r,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3.5 * sx, 13.5 * sy, 7 * sx, 7 * sy),
        r,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(13.5 * sx, 13.5 * sy, 7 * sx, 7 * sy),
        r,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_MenuIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
