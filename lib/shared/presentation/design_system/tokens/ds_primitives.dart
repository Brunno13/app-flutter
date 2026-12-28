import 'package:flutter/material.dart';

/// Primitive cool-graphite neutral color scale from the Unified Mobile Design
/// System (Doop canvas `HG3KuScfYr`).
///
/// Screens and components must consume semantic tokens from [DsColorTokens]
/// rather than referencing primitive ramps directly.
abstract final class DsNeutralPalette {
  static const Color n0 = Color(0xFFFFFFFF);
  static const Color n50 = Color(0xFFF5F7F9);
  static const Color n100 = Color(0xFFEEF0F4);
  static const Color n200 = Color(0xFFE0E3E8);
  static const Color n300 = Color(0xFFCDD1D8);
  static const Color n400 = Color(0xFFA0A5AD);
  static const Color n500 = Color(0xFF7B8188);
  static const Color n600 = Color(0xFF62666E);
  static const Color n700 = Color(0xFF4B5057);
  static const Color n800 = Color(0xFF31363C);
  static const Color n850 = Color(0xFF25292F);
  static const Color n900 = Color(0xFF1D2127);
  static const Color n950 = Color(0xFF10141A);
  static const Color n1000 = Color(0xFF090C11);
}

/// Customizable brand color ramp (`--color-brand-50` .. `--color-brand-950`).
///
/// This is the single swap point for fork rebranding: pass a custom
/// [DsBrandPalette] to `AppTheme.buildLight` / `AppTheme.buildDark` to restyle
/// brand accents without editing screens or components.
@immutable
class DsBrandPalette {
  const DsBrandPalette({
    required this.c50,
    required this.c100,
    required this.c200,
    required this.c300,
    required this.c400,
    required this.c500,
    required this.c600,
    required this.c700,
    required this.c800,
    required this.c900,
    required this.c950,
  });

  /// Default Cobalt brand scale approved in the Unified Mobile Design System.
  const DsBrandPalette.cobalt()
    : c50 = const Color(0xFFF3F7FE),
      c100 = const Color(0xFFE4EDFF),
      c200 = const Color(0xFFCADBFE),
      c300 = const Color(0xFFA2C1FE),
      c400 = const Color(0xFF719EFE),
      c500 = const Color(0xFF497EF7),
      c600 = const Color(0xFF3364DB),
      c700 = const Color(0xFF2551BB),
      c800 = const Color(0xFF183C95),
      c900 = const Color(0xFF0D2768),
      c950 = const Color(0xFF041546);

  final Color c50;
  final Color c100;
  final Color c200;
  final Color c300;
  final Color c400;
  final Color c500;
  final Color c600;
  final Color c700;
  final Color c800;
  final Color c900;
  final Color c950;
}

/// Primitive green color scale (success semantic family).
abstract final class DsGreenPalette {
  static const Color c50 = Color(0xFFEEFBF1);
  static const Color c100 = Color(0xFFDBF5E1);
  static const Color c200 = Color(0xFFBAE8C5);
  static const Color c300 = Color(0xFF8CD59F);
  static const Color c400 = Color(0xFF57B977);
  static const Color c500 = Color(0xFF259F56);
  static const Color c600 = Color(0xFF008542);
  static const Color c700 = Color(0xFF046D36);
  static const Color c800 = Color(0xFF015428);
  static const Color c900 = Color(0xFF003818);
  static const Color c950 = Color(0xFF01220C);
}

/// Primitive amber color scale (warning semantic family).
abstract final class DsAmberPalette {
  static const Color c50 = Color(0xFFFFF5EB);
  static const Color c100 = Color(0xFFFFE9D1);
  static const Color c200 = Color(0xFFFAD3A7);
  static const Color c300 = Color(0xFFFABE77);
  static const Color c400 = Color(0xFFF1A540);
  static const Color c500 = Color(0xFFD98B09);
  static const Color c600 = Color(0xFF996103);
  static const Color c700 = Color(0xFF7E4F01);
  static const Color c800 = Color(0xFF613C01);
  static const Color c900 = Color(0xFF422700);
  static const Color c950 = Color(0xFF281600);
}

/// Primitive red color scale (error/destructive semantic family).
abstract final class DsRedPalette {
  static const Color c50 = Color(0xFFFFF4F3);
  static const Color c100 = Color(0xFFFEE7E4);
  static const Color c200 = Color(0xFFFECDC8);
  static const Color c300 = Color(0xFFFEA69E);
  static const Color c400 = Color(0xFFFE6C66);
  static const Color c500 = Color(0xFFE64343);
  static const Color c600 = Color(0xFFC9222B);
  static const Color c700 = Color(0xFFAA0D1D);
  static const Color c800 = Color(0xFF860012);
  static const Color c900 = Color(0xFF5D0009);
  static const Color c950 = Color(0xFF3A0104);
}

/// Primitive blue/azure color scale (info semantic family).
abstract final class DsBluePalette {
  static const Color c50 = Color(0xFFEFF8FE);
  static const Color c100 = Color(0xFFDBF0FE);
  static const Color c200 = Color(0xFFB5E2FE);
  static const Color c300 = Color(0xFF80CBF8);
  static const Color c400 = Color(0xFF43ADE5);
  static const Color c500 = Color(0xFF0791CA);
  static const Color c600 = Color(0xFF0178A8);
  static const Color c700 = Color(0xFF01628B);
  static const Color c800 = Color(0xFF004B6C);
  static const Color c900 = Color(0xFF00324A);
  static const Color c950 = Color(0xFF011D2D);
}

/// Primitive alpha overlays derived from `neutral-950` (dark) and white (light).
abstract final class DsAlphaPalette {
  static const Color dark8 = Color(0x1410141A);
  static const Color dark12 = Color(0x1F10141A);
  static const Color dark16 = Color(0x2910141A);
  static const Color dark32 = Color(0x5210141A);
  static const Color dark56 = Color(0x8F10141A);
  static const Color dark72 = Color(0xB810141A);

  static const Color light8 = Color(0x14FFFFFF);
  static const Color light12 = Color(0x1FFFFFFF);
  static const Color light16 = Color(0x29FFFFFF);
}

/// Primitive and semantic opacity scale.
abstract final class DsOpacity {
  static const double o0 = 0.0;
  static const double o8 = 0.08;
  static const double o12 = 0.12;
  static const double o16 = 0.16;
  static const double o38 = 0.38;
  static const double o64 = 0.64;
  static const double o100 = 1.0;

  static const double stateHover = o8;
  static const double statePressed = o12;
  static const double stateDragged = o16;
  static const double disabled = o38;
}

/// Primitive 4pt spacing scale (`--spacing-*`).
abstract final class DsSpacing {
  static const double s0 = 0.0;
  static const double half = 2.0;
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s5 = 20.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
  static const double s16 = 64.0;
}

/// Primitive corner radii (`--radius-*`).
abstract final class DsRadius {
  static const double none = 0.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double full = 9999.0;
}

/// Primitive and semantic border widths (`--border-width-*`).
abstract final class DsBorderWidth {
  static const double w1 = 1.0;
  static const double w2 = 2.0;

  static const double defaultWidth = w1;
  static const double control = 1.25;
  static const double strong = w2;
  static const double focus = w2;
}

/// Standardized icon, control, touch-target and chrome dimensions (`--size-*`).
abstract final class DsSizes {
  static const double iconXs = 16.0;
  static const double iconCompact = 18.0;
  static const double iconSm = 20.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;
  static const double iconHero = 48.0;

  static const double iconBoxXs = 28;
  static const double iconBoxSm = 36.0;
  static const double iconBoxHero = 64.0;

  static const double avatarXs = 24.0;
  static const double avatarSm = 32.0;
  static const double avatarMd = 40.0;
  static const double avatarLg = 48.0;
  static const double avatarXl = 64.0;
  static const double avatarXxl = 96.0;

  static const double touchTargetMin = 44.0;
  static const double touchTarget = 48.0;

  static const double controlSm = 36.0;
  static const double controlMd = 48.0;
  static const double controlLg = 56.0;

  static const double appBarHeight = 56.0;
  static const double bottomNavHeight = 60.0;
  static const double bottomNavIcon = 22.0;
}

/// Responsive window breakpoints and readable container widths.
abstract final class DsBreakpoints {
  static const double medium = 600.0;
  static const double expanded = 840.0;
  static const double containerReadable = 640.0;
}

/// Motion durations and easing curves (always respect OS Reduce Motion).
abstract final class DsMotion {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 350);

  static const Curve standard = Curves.easeInOutCubic;
  static const Curve decelerate = Curves.easeOutCubic;
  static const Curve accelerate = Curves.easeInCubic;
  static const Curve linear = Curves.linear;

  /// Returns [Duration.zero] when the OS Reduce Motion accessibility setting
  /// is enabled, otherwise [duration].
  static Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
