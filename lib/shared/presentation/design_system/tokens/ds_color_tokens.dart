import 'package:app_flutter/shared/presentation/design_system/tokens/ds_primitives.dart';
import 'package:flutter/material.dart';

/// Semantic color tokens from the Unified Mobile Design System (Light & Dark).
///
/// Registered as a [ThemeExtension] on `ThemeData` so features and shared
/// components can resolve semantic colors (including `success`, `warning`,
/// `info`, subtle/raised surfaces, and state layers) without importing `app/`.
@immutable
class DsColorTokens extends ThemeExtension<DsColorTokens> {
  const DsColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceRaised,
    required this.surfaceInverse,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.textInverse,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primaryInverse,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.successInverse,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.warningInverse,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.errorInverse,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.focusRing,
    required this.selected,
    required this.onSelected,
    required this.pressed,
    required this.disabled,
    required this.scrim,
    required this.overlay,
    required this.onOverlay,
    required this.shadow,
  });

  /// Light semantic palette derived from the approved primitive ramps and
  /// customizable [brand] ramp.
  factory DsColorTokens.light({
    DsBrandPalette brand = const DsBrandPalette.cobalt(),
  }) => DsColorTokens(
    background: DsNeutralPalette.n50,
    surface: DsNeutralPalette.n0,
    surfaceSubtle: DsNeutralPalette.n100,
    surfaceRaised: DsNeutralPalette.n0,
    surfaceInverse: DsNeutralPalette.n900,
    textPrimary: DsNeutralPalette.n950,
    textSecondary: DsNeutralPalette.n600,
    textDisabled: DsNeutralPalette.n400,
    textInverse: DsNeutralPalette.n50,
    border: DsNeutralPalette.n300,
    borderStrong: DsNeutralPalette.n500,
    divider: DsNeutralPalette.n200,
    primary: brand.c600,
    onPrimary: DsNeutralPalette.n0,
    primaryContainer: brand.c100,
    onPrimaryContainer: brand.c900,
    primaryInverse: brand.c300,
    secondary: DsNeutralPalette.n800,
    onSecondary: DsNeutralPalette.n0,
    secondaryContainer: DsNeutralPalette.n200,
    onSecondaryContainer: DsNeutralPalette.n900,
    success: DsGreenPalette.c700,
    onSuccess: DsNeutralPalette.n0,
    successContainer: DsGreenPalette.c50,
    onSuccessContainer: DsGreenPalette.c900,
    successInverse: DsGreenPalette.c300,
    warning: DsAmberPalette.c700,
    onWarning: DsNeutralPalette.n0,
    warningContainer: DsAmberPalette.c50,
    onWarningContainer: DsAmberPalette.c900,
    warningInverse: DsAmberPalette.c300,
    error: DsRedPalette.c600,
    onError: DsNeutralPalette.n0,
    errorContainer: DsRedPalette.c50,
    onErrorContainer: DsRedPalette.c900,
    errorInverse: DsRedPalette.c300,
    info: DsBluePalette.c700,
    onInfo: DsNeutralPalette.n0,
    infoContainer: DsBluePalette.c50,
    onInfoContainer: DsBluePalette.c900,
    focusRing: brand.c600,
    selected: brand.c100,
    onSelected: brand.c900,
    pressed: DsAlphaPalette.dark12,
    disabled: DsAlphaPalette.dark12,
    scrim: DsAlphaPalette.dark56,
    overlay: DsAlphaPalette.dark32,
    onOverlay: DsNeutralPalette.n0,
    shadow: DsAlphaPalette.dark16,
  );

  /// Dark semantic palette using tonal surface elevation (`n1000` -> `n850`).
  factory DsColorTokens.dark({
    DsBrandPalette brand = const DsBrandPalette.cobalt(),
  }) => DsColorTokens(
    background: DsNeutralPalette.n1000,
    surface: DsNeutralPalette.n950,
    surfaceSubtle: DsNeutralPalette.n900,
    surfaceRaised: DsNeutralPalette.n850,
    surfaceInverse: DsNeutralPalette.n100,
    textPrimary: DsNeutralPalette.n50,
    textSecondary: DsNeutralPalette.n400,
    textDisabled: DsNeutralPalette.n600,
    textInverse: DsNeutralPalette.n900,
    border: DsNeutralPalette.n700,
    borderStrong: DsNeutralPalette.n500,
    divider: DsNeutralPalette.n800,
    primary: brand.c400,
    onPrimary: brand.c950,
    primaryContainer: brand.c800,
    onPrimaryContainer: brand.c100,
    primaryInverse: brand.c600,
    secondary: DsNeutralPalette.n200,
    onSecondary: DsNeutralPalette.n900,
    secondaryContainer: DsNeutralPalette.n800,
    onSecondaryContainer: DsNeutralPalette.n100,
    success: DsGreenPalette.c300,
    onSuccess: DsGreenPalette.c950,
    successContainer: DsGreenPalette.c950,
    onSuccessContainer: DsGreenPalette.c100,
    successInverse: DsGreenPalette.c700,
    warning: DsAmberPalette.c300,
    onWarning: DsAmberPalette.c950,
    warningContainer: DsAmberPalette.c950,
    onWarningContainer: DsAmberPalette.c100,
    warningInverse: DsAmberPalette.c700,
    error: DsRedPalette.c300,
    onError: DsRedPalette.c950,
    errorContainer: DsRedPalette.c950,
    onErrorContainer: DsRedPalette.c100,
    errorInverse: DsRedPalette.c600,
    info: DsBluePalette.c300,
    onInfo: DsBluePalette.c950,
    infoContainer: DsBluePalette.c950,
    onInfoContainer: DsBluePalette.c100,
    focusRing: brand.c400,
    selected: brand.c800,
    onSelected: brand.c100,
    pressed: DsAlphaPalette.light12,
    disabled: DsAlphaPalette.light12,
    scrim: DsAlphaPalette.dark72,
    overlay: DsAlphaPalette.dark56,
    onOverlay: DsNeutralPalette.n0,
    shadow: DsAlphaPalette.dark72,
  );

  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceRaised;
  final Color surfaceInverse;

  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color textInverse;

  final Color border;
  final Color borderStrong;
  final Color divider;

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color primaryInverse;

  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color successInverse;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color warningInverse;

  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color errorInverse;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;

  final Color focusRing;
  final Color selected;
  final Color onSelected;
  final Color pressed;
  final Color disabled;
  final Color scrim;
  final Color overlay;
  final Color onOverlay;
  final Color shadow;

  /// Maps semantic tokens onto Flutter's Material 3 [ColorScheme] without
  /// seed-based color drift.
  ColorScheme toColorScheme(Brightness brightness) => ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    secondary: secondary,
    onSecondary: onSecondary,
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: onSecondaryContainer,
    tertiary: success,
    onTertiary: onSuccess,
    tertiaryContainer: successContainer,
    onTertiaryContainer: onSuccessContainer,
    error: error,
    onError: onError,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: surface,
    onSurface: textPrimary,
    surfaceContainerLowest: background,
    surfaceContainerLow: surface,
    surfaceContainer: surfaceSubtle,
    surfaceContainerHigh: surfaceRaised,
    surfaceContainerHighest: surfaceSubtle,
    onSurfaceVariant: textSecondary,
    outline: border,
    outlineVariant: divider,
    shadow: shadow,
    scrim: scrim,
    inverseSurface: surfaceInverse,
    onInverseSurface: textInverse,
    inversePrimary: primaryInverse,
    surfaceTint: Colors.transparent,
  );

  @override
  DsColorTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceRaised,
    Color? surfaceInverse,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? textInverse,
    Color? border,
    Color? borderStrong,
    Color? divider,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? primaryInverse,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? successInverse,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? warningInverse,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? errorInverse,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? focusRing,
    Color? selected,
    Color? onSelected,
    Color? pressed,
    Color? disabled,
    Color? scrim,
    Color? overlay,
    Color? onOverlay,
    Color? shadow,
  }) => DsColorTokens(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfaceInverse: surfaceInverse ?? this.surfaceInverse,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textDisabled: textDisabled ?? this.textDisabled,
    textInverse: textInverse ?? this.textInverse,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    divider: divider ?? this.divider,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    primaryContainer: primaryContainer ?? this.primaryContainer,
    onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
    primaryInverse: primaryInverse ?? this.primaryInverse,
    secondary: secondary ?? this.secondary,
    onSecondary: onSecondary ?? this.onSecondary,
    secondaryContainer: secondaryContainer ?? this.secondaryContainer,
    onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    successContainer: successContainer ?? this.successContainer,
    onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    successInverse: successInverse ?? this.successInverse,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
    warningContainer: warningContainer ?? this.warningContainer,
    onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    warningInverse: warningInverse ?? this.warningInverse,
    error: error ?? this.error,
    onError: onError ?? this.onError,
    errorContainer: errorContainer ?? this.errorContainer,
    onErrorContainer: onErrorContainer ?? this.onErrorContainer,
    errorInverse: errorInverse ?? this.errorInverse,
    info: info ?? this.info,
    onInfo: onInfo ?? this.onInfo,
    infoContainer: infoContainer ?? this.infoContainer,
    onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    focusRing: focusRing ?? this.focusRing,
    selected: selected ?? this.selected,
    onSelected: onSelected ?? this.onSelected,
    pressed: pressed ?? this.pressed,
    disabled: disabled ?? this.disabled,
    scrim: scrim ?? this.scrim,
    overlay: overlay ?? this.overlay,
    onOverlay: onOverlay ?? this.onOverlay,
    shadow: shadow ?? this.shadow,
  );

  @override
  DsColorTokens lerp(covariant ThemeExtension<DsColorTokens>? other, double t) {
    if (other is! DsColorTokens) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return DsColorTokens(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceSubtle: mix(surfaceSubtle, other.surfaceSubtle),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceInverse: mix(surfaceInverse, other.surfaceInverse),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textDisabled: mix(textDisabled, other.textDisabled),
      textInverse: mix(textInverse, other.textInverse),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      divider: mix(divider, other.divider),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryContainer: mix(primaryContainer, other.primaryContainer),
      onPrimaryContainer: mix(onPrimaryContainer, other.onPrimaryContainer),
      primaryInverse: mix(primaryInverse, other.primaryInverse),
      secondary: mix(secondary, other.secondary),
      onSecondary: mix(onSecondary, other.onSecondary),
      secondaryContainer: mix(secondaryContainer, other.secondaryContainer),
      onSecondaryContainer: mix(
        onSecondaryContainer,
        other.onSecondaryContainer,
      ),
      success: mix(success, other.success),
      onSuccess: mix(onSuccess, other.onSuccess),
      successContainer: mix(successContainer, other.successContainer),
      onSuccessContainer: mix(onSuccessContainer, other.onSuccessContainer),
      successInverse: mix(successInverse, other.successInverse),
      warning: mix(warning, other.warning),
      onWarning: mix(onWarning, other.onWarning),
      warningContainer: mix(warningContainer, other.warningContainer),
      onWarningContainer: mix(onWarningContainer, other.onWarningContainer),
      warningInverse: mix(warningInverse, other.warningInverse),
      error: mix(error, other.error),
      onError: mix(onError, other.onError),
      errorContainer: mix(errorContainer, other.errorContainer),
      onErrorContainer: mix(onErrorContainer, other.onErrorContainer),
      errorInverse: mix(errorInverse, other.errorInverse),
      info: mix(info, other.info),
      onInfo: mix(onInfo, other.onInfo),
      infoContainer: mix(infoContainer, other.infoContainer),
      onInfoContainer: mix(onInfoContainer, other.onInfoContainer),
      focusRing: mix(focusRing, other.focusRing),
      selected: mix(selected, other.selected),
      onSelected: mix(onSelected, other.onSelected),
      pressed: mix(pressed, other.pressed),
      disabled: mix(disabled, other.disabled),
      scrim: mix(scrim, other.scrim),
      overlay: mix(overlay, other.overlay),
      onOverlay: mix(onOverlay, other.onOverlay),
      shadow: mix(shadow, other.shadow),
    );
  }
}
