import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Central application theme built directly from the Unified Mobile Design
/// System tokens (Light & Dark).
///
/// Forks can rebrand the application by passing a custom [DsBrandPalette]
/// (and optionally a custom [fontFamily]) to [buildLight] and [buildDark].
abstract final class AppTheme {
  static final ThemeData light = buildLight();
  static final ThemeData dark = buildDark();

  static ThemeData buildLight({
    DsBrandPalette brand = const DsBrandPalette.cobalt(),
    String fontFamily = DsTypography.fontFamily,
  }) => _build(Brightness.light, brand: brand, fontFamily: fontFamily);

  static ThemeData buildDark({
    DsBrandPalette brand = const DsBrandPalette.cobalt(),
    String fontFamily = DsTypography.fontFamily,
  }) => _build(Brightness.dark, brand: brand, fontFamily: fontFamily);

  static ThemeData _build(
    Brightness brightness, {
    required DsBrandPalette brand,
    required String fontFamily,
  }) {
    final dsColors = brightness == Brightness.light
        ? DsColorTokens.light(brand: brand)
        : DsColorTokens.dark(brand: brand);
    final dsTypography = DsTypographyTokens.fromColors(
      dsColors,
      fontFamily: fontFamily,
    );
    const dsLayout = DsLayoutTokens.standard;

    final colorScheme = dsColors.toColorScheme(brightness);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
    );
    final text = dsTypography.toTextTheme(base.textTheme);

    final controlShape = RoundedRectangleBorder(
      borderRadius: dsLayout.controlBorderRadius,
    );
    final containerShape = RoundedRectangleBorder(
      borderRadius: dsLayout.containerBorderRadius,
    );
    final dividerSide = BorderSide(
      color: dsColors.divider,
      width: dsLayout.borderDefault,
    );
    final borderSide = BorderSide(
      color: dsColors.border,
      width: dsLayout.borderDefault,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: dsLayout.controlBorderRadius,
      borderSide: borderSide,
    );

    final primaryAction = ElevatedButton.styleFrom(
      backgroundColor: dsColors.primary,
      foregroundColor: dsColors.onPrimary,
      disabledBackgroundColor: dsColors.disabled,
      disabledForegroundColor: dsColors.textDisabled,
      elevation: 0,
      shadowColor: Colors.transparent,
      minimumSize: Size(0, dsLayout.controlMd),
      shape: controlShape,
      textStyle: dsTypography.labelLg,
      padding: EdgeInsets.symmetric(
        horizontal: dsLayout.insetLg,
        vertical: dsLayout.insetMd,
      ),
    );

    Color tabColor(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? dsColors.primary
        : dsColors.textSecondary;

    return base.copyWith(
      scaffoldBackgroundColor: dsColors.background,
      textTheme: text,
      iconTheme: IconThemeData(
        size: AppLayout.icon,
        color: dsColors.textPrimary,
      ),
      dividerTheme: DividerThemeData(
        color: dsColors.divider,
        thickness: dsLayout.borderDefault,
        space: dsLayout.borderDefault,
      ),
      cardTheme: CardThemeData(
        color: dsColors.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: containerShape.copyWith(side: dividerSide),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: dsColors.surface,
        foregroundColor: dsColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: dsTypography.titleMd,
        toolbarHeight: DsSizes.appBarHeight,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: dsColors.divider,
            width: dsLayout.borderDefault,
          ),
        ),
        systemOverlayStyle: systemUi(colorScheme),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? dsColors.surfaceSubtle
              : dsColors.surface,
        ),
        isDense: true,
        labelStyle: WidgetStateTextStyle.resolveWith(
          (states) => dsTypography.bodyMd.copyWith(
            color: states.contains(WidgetState.disabled)
                ? dsColors.textDisabled
                : dsColors.textSecondary,
          ),
        ),
        hintStyle: dsTypography.bodyMd.copyWith(color: dsColors.textSecondary),
        errorStyle: dsTypography.caption.copyWith(color: dsColors.error),
        helperStyle: dsTypography.caption.copyWith(
          color: dsColors.textSecondary,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder.copyWith(borderSide: dividerSide),
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(
            color: dsColors.focusRing,
            width: dsLayout.borderDefault,
          ),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(
            color: dsColors.error,
            width: dsLayout.borderDefault,
          ),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(
            color: dsColors.error,
            width: dsLayout.borderDefault,
          ),
        ),
        contentPadding: AppLayout.fieldPadding,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryAction),
      filledButtonTheme: FilledButtonThemeData(style: primaryAction),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dsColors.textPrimary,
          backgroundColor: dsColors.surface,
          disabledForegroundColor: dsColors.textDisabled,
          minimumSize: Size(0, dsLayout.controlMd),
          padding: EdgeInsets.symmetric(horizontal: dsLayout.insetLg),
          textStyle: dsTypography.labelLg,
          shape: controlShape,
          side: borderSide,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dsColors.primary,
          disabledForegroundColor: dsColors.textDisabled,
          shape: controlShape,
          textStyle: dsTypography.labelLg,
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: dsTypography.titleSm,
        subtitleTextStyle: dsTypography.caption,
        iconColor: dsColors.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppLayout.lg),
        horizontalTitleGap: AppLayout.md,
        minVerticalPadding: AppLayout.sm,
        minTileHeight: dsLayout.touchTarget,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dsColors.surfaceInverse,
        contentTextStyle: dsTypography.bodySm.copyWith(
          color: dsColors.textInverse,
        ),
        actionTextColor: dsColors.primaryInverse,
        shape: controlShape,
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dsColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: containerShape,
        titleTextStyle: dsTypography.titleLg,
        contentTextStyle: dsTypography.bodySm,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dsColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: dsColors.scrim,
        shape: RoundedRectangleBorder(borderRadius: dsLayout.sheetBorderRadius),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: dsColors.primary,
        foregroundColor: dsColors.onPrimary,
        shape: controlShape,
        elevation: 0,
        sizeConstraints: BoxConstraints.tightFor(
          width: dsLayout.touchTarget,
          height: dsLayout.touchTarget,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          if (states.contains(WidgetState.disabled)) return dsColors.divider;
          return dsColors.borderStrong;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          final disabled = states.contains(WidgetState.disabled);
          if (selected) {
            return disabled ? dsColors.disabled : dsColors.primary;
          }
          return disabled ? dsColors.disabled : dsColors.surfaceSubtle;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          final disabled = states.contains(WidgetState.disabled);
          if (disabled) return dsColors.textDisabled;
          return selected ? dsColors.onPrimary : dsColors.textSecondary;
        }),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: DsSizes.bottomNavHeight,
        backgroundColor: dsColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: tabColor(states),
            size: DsSizes.bottomNavIcon,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => dsTypography.labelSm.copyWith(color: tabColor(states)),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[dsColors, dsTypography, dsLayout],
    );
  }

  static SystemUiOverlayStyle systemUi(ColorScheme colors) =>
      (colors.brightness == Brightness.light
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: colors.surface,
          );
}
