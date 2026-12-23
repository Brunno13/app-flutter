import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ColorScheme _palette(Brightness brightness) {
    final light = brightness == Brightness.light;
    Color pair(int day, int night) => Color(light ? day : night);
    final primary = pair(0xff007aff, 0xff3395ff);
    return ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      surface: pair(0xffffffff, 0xff1e1e1e),
      surfaceContainerLowest: pair(0xfff5f5f5, 0xff121212),
      onSurface: pair(0xff333333, 0xffebebeb),
      onSurfaceVariant: pair(0xff666666, 0xffa0a0a0),
      outlineVariant: pair(0xffdddddd, 0xff343434),
      tertiary: pair(0xff4caf50, 0xff81c784),
      error: pair(0xffd83244, 0xffff5147),
      onError: pair(0xffffffff, 0xff1e1e1e),
    );
  }

  // Keep the platform font and system text scaling across both palettes.
  static TextTheme _typography(TextTheme base, ColorScheme colors) {
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.3,
      Color? color,
    }) => base.bodyMedium!.copyWith(
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color ?? colors.onSurface,
      letterSpacing: 0,
    );
    return base.copyWith(
      headlineSmall: style(20, FontWeight.w700, height: 1.25),
      titleLarge: style(18, FontWeight.w600),
      titleMedium: style(15, FontWeight.w500),
      titleSmall: style(14, FontWeight.w600),
      bodyLarge: style(14, FontWeight.w400),
      bodyMedium: style(14, FontWeight.w400),
      bodySmall: style(12, FontWeight.w400, color: colors.onSurfaceVariant),
      labelLarge: style(15, FontWeight.w700),
      labelMedium: style(12, FontWeight.w700),
      labelSmall: style(11, FontWeight.w500, height: 1.15),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final c = _palette(brightness);
    final base = ThemeData(colorScheme: c);
    final text = _typography(base.textTheme, c);
    final border = BorderSide(color: c.outlineVariant);
    const shape = RoundedRectangleBorder(borderRadius: AppLayout.radius);
    final input = OutlineInputBorder(
      borderRadius: AppLayout.radius,
      borderSide: border,
    );
    final action = ElevatedButton.styleFrom(
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      disabledBackgroundColor: c.primary.withValues(alpha: 0.55),
      disabledForegroundColor: c.onPrimary.withValues(alpha: 0.85),
      elevation: 0,
      minimumSize: const Size(0, AppLayout.actionHeight),
      shape: shape,
      textStyle: text.labelLarge,
      padding: AppLayout.fieldPadding,
    );
    Color tabColor(Set<WidgetState> states) =>
        states.contains(WidgetState.selected) ? c.primary : c.onSurfaceVariant;
    return base.copyWith(
      scaffoldBackgroundColor: c.surfaceContainerLowest,
      textTheme: text,
      iconTheme: IconThemeData(size: AppLayout.icon, color: c.onSurface),
      dividerTheme: DividerThemeData(
        color: c.outlineVariant,
        thickness: 0.5,
        space: 0.5,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: shape.copyWith(side: border),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: c.surface,
        foregroundColor: c.onSurface,
        titleTextStyle: text.titleLarge,
        toolbarHeight: AppLayout.navigationHeight,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: c.outlineVariant, width: 0.5)),
        systemOverlayStyle: systemUi(c),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? c.surface.withValues(alpha: 0.55)
              : c.surface,
        ),
        isDense: true,
        labelStyle: WidgetStateTextStyle.resolveWith(
          (states) => text.bodyLarge!.copyWith(
            color: states.contains(WidgetState.disabled)
                ? c.onSurfaceVariant.withValues(alpha: 0.65)
                : c.onSurfaceVariant,
          ),
        ),
        border: input,
        enabledBorder: input,
        disabledBorder: input.copyWith(
          borderSide: BorderSide(
            color: c.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        focusedBorder: input.copyWith(
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        contentPadding: AppLayout.fieldPadding,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: action),
      filledButtonTheme: FilledButtonThemeData(style: action),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.onSurface,
          backgroundColor: c.surfaceContainerLowest,
          minimumSize: const Size(0, AppLayout.choiceHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppLayout.xs),
          textStyle: text.labelMedium,
          shape: shape,
          side: border,
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppLayout.lg),
        horizontalTitleGap: AppLayout.md,
        minVerticalPadding: AppLayout.sm,
        minTileHeight: kMinInteractiveDimension,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.onInverseSurface),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: shape,
        elevation: 1,
        sizeConstraints: const BoxConstraints.tightFor(
          width: kMinInteractiveDimension,
          height: kMinInteractiveDimension,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          final disabled = states.contains(WidgetState.disabled);
          if (selected) {
            return disabled ? c.primary.withValues(alpha: 0.45) : c.primary;
          }
          return disabled
              ? c.outlineVariant.withValues(alpha: 0.55)
              : c.outlineVariant;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final disabled = states.contains(WidgetState.disabled);
          final base = brightness == Brightness.light
              ? Colors.white
              : c.onSurface;
          return disabled ? base.withValues(alpha: 0.72) : base;
        }),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppLayout.navigationHeight,
        backgroundColor: c.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: tabColor(states),
            size: AppLayout.navigationIcon,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall!.copyWith(color: tabColor(states)),
        ),
      ),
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
