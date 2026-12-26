import 'dart:ui';

import 'package:app_flutter/shared/presentation/design_system/tokens/ds_primitives.dart';
import 'package:flutter/material.dart';

/// Semantic spacing, radius, border width, and control-size tokens registered
/// as a [ThemeExtension] on `ThemeData`.
@immutable
class DsLayoutTokens extends ThemeExtension<DsLayoutTokens> {
  const DsLayoutTokens({
    this.screenMargin = DsSpacing.s4,
    this.gutter = DsSpacing.s4,
    this.sectionGap = DsSpacing.s8,
    this.gapXs = DsSpacing.s1,
    this.gapSm = DsSpacing.s2,
    this.gapMd = DsSpacing.s3,
    this.gapLg = DsSpacing.s4,
    this.gapXl = DsSpacing.s6,
    this.insetSm = DsSpacing.s2,
    this.insetMd = DsSpacing.s3,
    this.insetLg = DsSpacing.s4,
    this.focusOffset = DsSpacing.half,
    this.radiusControl = DsRadius.sm,
    this.radiusContainer = DsRadius.md,
    this.radiusSheet = DsRadius.xl,
    this.borderDefault = DsBorderWidth.defaultWidth,
    this.borderStrong = DsBorderWidth.strong,
    this.borderFocus = DsBorderWidth.focus,
    this.touchTargetMin = DsSizes.touchTargetMin,
    this.touchTarget = DsSizes.touchTarget,
    this.controlSm = DsSizes.controlSm,
    this.controlMd = DsSizes.controlMd,
    this.controlLg = DsSizes.controlLg,
    this.dividerInsetLeading = DsSpacing.s16,
  });

  static const DsLayoutTokens standard = DsLayoutTokens();

  final double screenMargin;
  final double gutter;
  final double sectionGap;

  final double gapXs;
  final double gapSm;
  final double gapMd;
  final double gapLg;
  final double gapXl;

  final double insetSm;
  final double insetMd;
  final double insetLg;
  final double focusOffset;

  final double radiusControl;
  final double radiusContainer;
  final double radiusSheet;

  final double borderDefault;
  final double borderStrong;
  final double borderFocus;

  final double touchTargetMin;
  final double touchTarget;
  final double controlSm;
  final double controlMd;
  final double controlLg;
  final double dividerInsetLeading;

  BorderRadius get controlBorderRadius => BorderRadius.circular(radiusControl);
  BorderRadius get containerBorderRadius =>
      BorderRadius.circular(radiusContainer);
  BorderRadius get sheetBorderRadius =>
      BorderRadius.vertical(top: Radius.circular(radiusSheet));

  @override
  DsLayoutTokens copyWith({
    double? screenMargin,
    double? gutter,
    double? sectionGap,
    double? gapXs,
    double? gapSm,
    double? gapMd,
    double? gapLg,
    double? gapXl,
    double? insetSm,
    double? insetMd,
    double? insetLg,
    double? focusOffset,
    double? radiusControl,
    double? radiusContainer,
    double? radiusSheet,
    double? borderDefault,
    double? borderStrong,
    double? borderFocus,
    double? touchTargetMin,
    double? touchTarget,
    double? controlSm,
    double? controlMd,
    double? controlLg,
    double? dividerInsetLeading,
  }) => DsLayoutTokens(
    screenMargin: screenMargin ?? this.screenMargin,
    gutter: gutter ?? this.gutter,
    sectionGap: sectionGap ?? this.sectionGap,
    gapXs: gapXs ?? this.gapXs,
    gapSm: gapSm ?? this.gapSm,
    gapMd: gapMd ?? this.gapMd,
    gapLg: gapLg ?? this.gapLg,
    gapXl: gapXl ?? this.gapXl,
    insetSm: insetSm ?? this.insetSm,
    insetMd: insetMd ?? this.insetMd,
    insetLg: insetLg ?? this.insetLg,
    focusOffset: focusOffset ?? this.focusOffset,
    radiusControl: radiusControl ?? this.radiusControl,
    radiusContainer: radiusContainer ?? this.radiusContainer,
    radiusSheet: radiusSheet ?? this.radiusSheet,
    borderDefault: borderDefault ?? this.borderDefault,
    borderStrong: borderStrong ?? this.borderStrong,
    borderFocus: borderFocus ?? this.borderFocus,
    touchTargetMin: touchTargetMin ?? this.touchTargetMin,
    touchTarget: touchTarget ?? this.touchTarget,
    controlSm: controlSm ?? this.controlSm,
    controlMd: controlMd ?? this.controlMd,
    controlLg: controlLg ?? this.controlLg,
    dividerInsetLeading: dividerInsetLeading ?? this.dividerInsetLeading,
  );

  @override
  DsLayoutTokens lerp(
    covariant ThemeExtension<DsLayoutTokens>? other,
    double t,
  ) {
    if (other is! DsLayoutTokens) return this;
    double mix(double a, double b) => lerpDouble(a, b, t)!;
    return DsLayoutTokens(
      screenMargin: mix(screenMargin, other.screenMargin),
      gutter: mix(gutter, other.gutter),
      sectionGap: mix(sectionGap, other.sectionGap),
      gapXs: mix(gapXs, other.gapXs),
      gapSm: mix(gapSm, other.gapSm),
      gapMd: mix(gapMd, other.gapMd),
      gapLg: mix(gapLg, other.gapLg),
      gapXl: mix(gapXl, other.gapXl),
      insetSm: mix(insetSm, other.insetSm),
      insetMd: mix(insetMd, other.insetMd),
      insetLg: mix(insetLg, other.insetLg),
      focusOffset: mix(focusOffset, other.focusOffset),
      radiusControl: mix(radiusControl, other.radiusControl),
      radiusContainer: mix(radiusContainer, other.radiusContainer),
      radiusSheet: mix(radiusSheet, other.radiusSheet),
      borderDefault: mix(borderDefault, other.borderDefault),
      borderStrong: mix(borderStrong, other.borderStrong),
      borderFocus: mix(borderFocus, other.borderFocus),
      touchTargetMin: mix(touchTargetMin, other.touchTargetMin),
      touchTarget: mix(touchTarget, other.touchTarget),
      controlSm: mix(controlSm, other.controlSm),
      controlMd: mix(controlMd, other.controlMd),
      controlLg: mix(controlLg, other.controlLg),
      dividerInsetLeading: mix(dividerInsetLeading, other.dividerInsetLeading),
    );
  }
}
