import 'package:flutter/material.dart';

abstract final class AppTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final background = isLight
        ? const Color(0xfff5f5f5)
        : const Color(0xff151517);
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff007aff),
          brightness: brightness,
        ).copyWith(
          surface: isLight ? Colors.white : const Color(0xff242426),
          primary: isLight ? const Color(0xff007aff) : const Color(0xff80bcff),
          onSurface: isLight ? const Color(0xff333333) : Colors.white,
          onSurfaceVariant: isLight
              ? const Color(0xff666666)
              : const Color(0xffcccccc),
          outlineVariant: isLight
              ? const Color(0xffdddddd)
              : const Color(0xff444446),
          error: isLight ? const Color(0xffdc3545) : const Color(0xffff868e),
        );
    final border = OutlineInputBorder(
      borderSide: BorderSide(color: colors.outlineVariant),
      borderRadius: BorderRadius.circular(8),
    );
    Color tabColor(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? colors.primary
        : colors.onSurfaceVariant;
    final base = ThemeData(colorScheme: colors);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 50),
          textStyle: base.textTheme.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 60,
        backgroundColor: colors.surface,
        elevation: 1,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: tabColor(states), size: 26),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: tabColor(states),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
