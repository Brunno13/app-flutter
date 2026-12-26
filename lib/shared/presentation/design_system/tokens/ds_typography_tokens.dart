import 'package:app_flutter/shared/presentation/design_system/tokens/ds_color_tokens.dart';
import 'package:flutter/material.dart';

/// Typography primitives and 13 semantic text roles from the Unified Mobile
/// Design System (Doop canvas `HG3KuScfYr`).
abstract final class DsTypography {
  static const String fontFamily = 'Inter';
  static const List<String> fontFamilyFallback = <String>[
    'SF Pro Text',
    'Roboto',
    'sans-serif',
  ];

  static const String monoFontFamily = 'JetBrains Mono';
  static const List<String> monoFontFamilyFallback = <String>[
    'SF Mono',
    'Roboto Mono',
    'monospace',
  ];

  static const double trackingTight = -0.3;
  static const double trackingNormal = 0.0;
  static const double trackingWide = 0.2;
}

/// Semantic typography tokens exposed as a [ThemeExtension] for direct access
/// to all 13 Doop type roles (including `caption` alongside `labelSm`).
@immutable
class DsTypographyTokens extends ThemeExtension<DsTypographyTokens> {
  const DsTypographyTokens({
    required this.display,
    required this.headlineLg,
    required this.headlineMd,
    required this.titleLg,
    required this.titleMd,
    required this.titleSm,
    required this.bodyLg,
    required this.bodyMd,
    required this.bodySm,
    required this.labelLg,
    required this.labelMd,
    required this.labelSm,
    required this.caption,
  });

  factory DsTypographyTokens.fromColors(
    DsColorTokens colors, {
    String fontFamily = DsTypography.fontFamily,
  }) {
    TextStyle role({
      required double size,
      required double lineHeight,
      required FontWeight weight,
      double letterSpacing = DsTypography.trackingNormal,
      Color? color,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: DsTypography.fontFamilyFallback,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      color: color ?? colors.textPrimary,
    );

    return DsTypographyTokens(
      display: role(
        size: 36,
        lineHeight: 44,
        weight: FontWeight.w700,
        letterSpacing: DsTypography.trackingTight,
      ),
      headlineLg: role(
        size: 28,
        lineHeight: 36,
        weight: FontWeight.w700,
        letterSpacing: DsTypography.trackingTight,
      ),
      headlineMd: role(size: 24, lineHeight: 32, weight: FontWeight.w600),
      titleLg: role(size: 20, lineHeight: 28, weight: FontWeight.w600),
      titleMd: role(size: 18, lineHeight: 24, weight: FontWeight.w600),
      titleSm: role(size: 16, lineHeight: 24, weight: FontWeight.w600),
      bodyLg: role(size: 18, lineHeight: 28, weight: FontWeight.w400),
      bodyMd: role(size: 16, lineHeight: 24, weight: FontWeight.w400),
      bodySm: role(
        size: 14,
        lineHeight: 20,
        weight: FontWeight.w400,
        color: colors.textSecondary,
      ),
      labelLg: role(size: 16, lineHeight: 20, weight: FontWeight.w500),
      labelMd: role(size: 14, lineHeight: 20, weight: FontWeight.w500),
      labelSm: role(
        size: 12,
        lineHeight: 16,
        weight: FontWeight.w500,
        letterSpacing: DsTypography.trackingWide,
      ),
      caption: role(
        size: 12,
        lineHeight: 16,
        weight: FontWeight.w400,
        color: colors.textSecondary,
      ),
    );
  }

  final TextStyle display;
  final TextStyle headlineLg;
  final TextStyle headlineMd;
  final TextStyle titleLg;
  final TextStyle titleMd;
  final TextStyle titleSm;
  final TextStyle bodyLg;
  final TextStyle bodyMd;
  final TextStyle bodySm;
  final TextStyle labelLg;
  final TextStyle labelMd;
  final TextStyle labelSm;
  final TextStyle caption;

  /// Maps the semantic roles onto Material's [TextTheme] so standard widgets
  /// inherit the Design System typography automatically.
  TextTheme toTextTheme(TextTheme base) => base.copyWith(
    displaySmall: display,
    headlineLarge: headlineLg,
    headlineMedium: headlineMd,
    headlineSmall: titleLg,
    titleLarge: titleMd,
    titleMedium: titleSm,
    titleSmall: labelMd.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: bodyMd,
    bodyMedium: bodySm.copyWith(color: bodyMd.color),
    bodySmall: caption,
    labelLarge: labelLg,
    labelMedium: labelMd,
    labelSmall: labelSm,
  );

  @override
  DsTypographyTokens copyWith({
    TextStyle? display,
    TextStyle? headlineLg,
    TextStyle? headlineMd,
    TextStyle? titleLg,
    TextStyle? titleMd,
    TextStyle? titleSm,
    TextStyle? bodyLg,
    TextStyle? bodyMd,
    TextStyle? bodySm,
    TextStyle? labelLg,
    TextStyle? labelMd,
    TextStyle? labelSm,
    TextStyle? caption,
  }) => DsTypographyTokens(
    display: display ?? this.display,
    headlineLg: headlineLg ?? this.headlineLg,
    headlineMd: headlineMd ?? this.headlineMd,
    titleLg: titleLg ?? this.titleLg,
    titleMd: titleMd ?? this.titleMd,
    titleSm: titleSm ?? this.titleSm,
    bodyLg: bodyLg ?? this.bodyLg,
    bodyMd: bodyMd ?? this.bodyMd,
    bodySm: bodySm ?? this.bodySm,
    labelLg: labelLg ?? this.labelLg,
    labelMd: labelMd ?? this.labelMd,
    labelSm: labelSm ?? this.labelSm,
    caption: caption ?? this.caption,
  );

  @override
  DsTypographyTokens lerp(
    covariant ThemeExtension<DsTypographyTokens>? other,
    double t,
  ) {
    if (other is! DsTypographyTokens) return this;
    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return DsTypographyTokens(
      display: mix(display, other.display),
      headlineLg: mix(headlineLg, other.headlineLg),
      headlineMd: mix(headlineMd, other.headlineMd),
      titleLg: mix(titleLg, other.titleLg),
      titleMd: mix(titleMd, other.titleMd),
      titleSm: mix(titleSm, other.titleSm),
      bodyLg: mix(bodyLg, other.bodyLg),
      bodyMd: mix(bodyMd, other.bodyMd),
      bodySm: mix(bodySm, other.bodySm),
      labelLg: mix(labelLg, other.labelLg),
      labelMd: mix(labelMd, other.labelMd),
      labelSm: mix(labelSm, other.labelSm),
      caption: mix(caption, other.caption),
    );
  }
}
