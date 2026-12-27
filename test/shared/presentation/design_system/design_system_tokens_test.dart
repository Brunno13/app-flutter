import 'dart:math' as math;

import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('DS-1 Foundations — Doop token parity', () {
    test('light and dark semantic color tokens match Doop approved values', () {
      final light = DsColorTokens.light();
      final dark = DsColorTokens.dark();

      expect(light.background, const Color(0xFFF5F7F9));
      expect(light.surface, const Color(0xFFFFFFFF));
      expect(light.surfaceSubtle, const Color(0xFFEEF0F4));
      expect(light.surfaceRaised, const Color(0xFFFFFFFF));
      expect(light.surfaceInverse, const Color(0xFF1D2127));
      expect(light.textPrimary, const Color(0xFF10141A));
      expect(light.textSecondary, const Color(0xFF62666E));
      expect(light.textDisabled, const Color(0xFFA0A5AD));
      expect(light.textInverse, const Color(0xFFF5F7F9));
      expect(light.border, const Color(0xFFCDD1D8));
      expect(light.borderStrong, const Color(0xFF7B8188));
      expect(light.divider, const Color(0xFFE0E3E8));
      expect(light.primary, const Color(0xFF3364DB));
      expect(light.onPrimary, const Color(0xFFFFFFFF));
      expect(light.primaryContainer, const Color(0xFFE4EDFF));
      expect(light.onPrimaryContainer, const Color(0xFF0D2768));
      expect(light.primaryInverse, const Color(0xFFA2C1FE));
      expect(light.success, const Color(0xFF046D36));
      expect(light.warning, const Color(0xFF7E4F01));
      expect(light.error, const Color(0xFFC9222B));
      expect(light.info, const Color(0xFF01628B));
      expect(light.focusRing, const Color(0xFF3364DB));
      expect(light.selected, const Color(0xFFE4EDFF));
      expect(light.onSelected, const Color(0xFF0D2768));

      expect(dark.background, const Color(0xFF090C11));
      expect(dark.surface, const Color(0xFF10141A));
      expect(dark.surfaceSubtle, const Color(0xFF1D2127));
      expect(dark.surfaceRaised, const Color(0xFF25292F));
      expect(dark.surfaceInverse, const Color(0xFFEEF0F4));
      expect(dark.textPrimary, const Color(0xFFF5F7F9));
      expect(dark.textSecondary, const Color(0xFFA0A5AD));
      expect(dark.textDisabled, const Color(0xFF62666E));
      expect(dark.textInverse, const Color(0xFF1D2127));
      expect(dark.border, const Color(0xFF4B5057));
      expect(dark.borderStrong, const Color(0xFF7B8188));
      expect(dark.divider, const Color(0xFF31363C));
      expect(dark.primary, const Color(0xFF719EFE));
      expect(dark.onPrimary, const Color(0xFF041546));
      expect(dark.primaryContainer, const Color(0xFF183C95));
      expect(dark.onPrimaryContainer, const Color(0xFFE4EDFF));
      expect(dark.primaryInverse, const Color(0xFF3364DB));
      expect(dark.success, const Color(0xFF8CD59F));
      expect(dark.warning, const Color(0xFFFABE77));
      expect(dark.error, const Color(0xFFFEA69E));
      expect(dark.info, const Color(0xFF80CBF8));
      expect(dark.focusRing, const Color(0xFF719EFE));
      expect(dark.selected, const Color(0xFF183C95));
      expect(dark.onSelected, const Color(0xFFE4EDFF));
    });

    test('WCAG 2.2 AA contrast holds for semantic pairs in light and dark', () {
      for (final tokens in [DsColorTokens.light(), DsColorTokens.dark()]) {
        // Primary & secondary text on all main surfaces >= 4.5:1.
        for (final surface in [
          tokens.background,
          tokens.surface,
          tokens.surfaceSubtle,
          tokens.surfaceRaised,
        ]) {
          expect(
            _contrastRatio(tokens.textPrimary, surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            _contrastRatio(tokens.textSecondary, surface),
            greaterThanOrEqualTo(4.5),
          );
        }

        // Foreground-on-container pairings >= 4.5:1.
        expect(
          _contrastRatio(tokens.onPrimary, tokens.primary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onPrimaryContainer, tokens.primaryContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onSecondary, tokens.secondary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(
            tokens.onSecondaryContainer,
            tokens.secondaryContainer,
          ),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onSuccess, tokens.success),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onSuccessContainer, tokens.successContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onWarning, tokens.warning),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onWarningContainer, tokens.warningContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onError, tokens.error),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onErrorContainer, tokens.errorContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onInfo, tokens.info),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.onInfoContainer, tokens.infoContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.textInverse, tokens.surfaceInverse),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.primaryInverse, tokens.surfaceInverse),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.successInverse, tokens.surfaceInverse),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.warningInverse, tokens.surfaceInverse),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.errorInverse, tokens.surfaceInverse),
          greaterThanOrEqualTo(4.5),
        );
        expect(tokens.onOverlay, DsNeutralPalette.n0);

        // Non-text geometric boundary (WCAG 1.4.11 >= 3.0:1).
        expect(
          _contrastRatio(tokens.borderStrong, tokens.surface),
          greaterThanOrEqualTo(3.0),
        );
      }
    });

    test('typography tokens cover all 13 Doop roles with Inter font', () {
      final type = DsTypographyTokens.fromColors(DsColorTokens.light());

      expect(type.display.fontFamily, 'Inter');
      expect(type.display.fontSize, 36);
      expect(type.display.fontWeight, FontWeight.w700);
      expect(type.display.letterSpacing, -0.3);

      expect(type.headlineLg.fontSize, 28);
      expect(type.headlineMd.fontSize, 24);
      expect(type.titleLg.fontSize, 20);
      expect(type.titleMd.fontSize, 18);
      expect(type.titleSm.fontSize, 16);
      expect(type.bodyLg.fontSize, 18);
      expect(type.bodyMd.fontSize, 16);
      expect(type.bodySm.fontSize, 14);
      expect(type.labelLg.fontSize, 16);
      expect(type.labelMd.fontSize, 14);
      expect(type.labelSm.fontSize, 12);
      expect(type.labelSm.letterSpacing, 0.2);
      expect(type.caption.fontSize, 12);
      expect(type.caption.fontWeight, FontWeight.w400);
    });

    test('layout tokens match Doop smartphone-first radii and dimensions', () {
      const layout = DsLayoutTokens.standard;
      expect(layout.radiusControl, 8);
      expect(layout.radiusContainer, 12);
      expect(layout.radiusSheet, 24);
      expect(layout.touchTargetMin, 44);
      expect(layout.touchTarget, 48);
      expect(layout.controlSm, 36);
      expect(layout.controlMd, 48);
      expect(layout.controlLg, 56);
      expect(DsSizes.appBarHeight, 56);
      expect(DsSizes.bottomNavHeight, 60);
      expect(DsSizes.iconCompact, 18);
      expect(DsSizes.iconBoxSm, 36);
      expect(DsSizes.iconBoxHero, 64);
      expect(DsSizes.avatarXs, 24);
      expect(DsSizes.avatarSm, 32);
      expect(DsSizes.avatarMd, 40);
      expect(DsSizes.avatarLg, 48);
      expect(DsSizes.avatarXl, 64);
      expect(DsSizes.avatarXxl, 96);
      expect(DsBorderWidth.control, 1.25);
      expect(layout.dividerInsetLeading, 64);
      expect(DsTypography.monoFontFamily, 'JetBrains Mono');
      expect(DsBreakpoints.medium, 600);
      expect(DsBreakpoints.expanded, 840);
      expect(DsBreakpoints.containerReadable, 640);
      expect(DsMotion.instant, const Duration(milliseconds: 100));
      expect(DsMotion.fast, const Duration(milliseconds: 150));
      expect(DsMotion.normal, const Duration(milliseconds: 250));
      expect(DsMotion.slow, const Duration(milliseconds: 350));
    });
  });

  group(
    'DS-1 Foundations — ThemeExtensions, rebranding and context lookup',
    () {
      test('copyWith and lerp behave consistently for all ThemeExtensions', () {
        final lightColors = DsColorTokens.light();
        final darkColors = DsColorTokens.dark();
        expect(
          lightColors.copyWith(primary: const Color(0xFF112233)).primary,
          const Color(0xFF112233),
        );
        expect(lightColors.lerp(null, 0.5), same(lightColors));
        expect(
          lightColors.lerp(darkColors, 0).background,
          lightColors.background,
        );
        expect(
          lightColors.lerp(darkColors, 1).background,
          darkColors.background,
        );

        final lightType = DsTypographyTokens.fromColors(lightColors);
        final darkType = DsTypographyTokens.fromColors(darkColors);
        expect(
          lightType.copyWith(display: lightType.headlineLg).display.fontSize,
          28,
        );
        expect(lightType.lerp(null, 0.5), same(lightType));
        expect(
          lightType.lerp(darkType, 1).bodyMd.color,
          darkColors.textPrimary,
        );

        const layout = DsLayoutTokens.standard;
        final dense = layout.copyWith(radiusControl: 4, screenMargin: 12);
        expect(dense.radiusControl, 4);
        expect(layout.lerp(null, 0.5), same(layout));
        expect(layout.lerp(dense, 0.5).radiusControl, 6);
      });

      test(
        'custom DsBrandPalette rebrands light and dark AppTheme in one swap',
        () {
          const emeraldBrand = DsBrandPalette(
            c50: Color(0xFFECFDF5),
            c100: Color(0xFFD1FAE5),
            c200: Color(0xFFA7F3D0),
            c300: Color(0xFF6EE7B7),
            c400: Color(0xFF34D399),
            c500: Color(0xFF10B981),
            c600: Color(0xFF059669),
            c700: Color(0xFF047857),
            c800: Color(0xFF065F46),
            c900: Color(0xFF064E3B),
            c950: Color(0xFF022C22),
          );

          final light = AppTheme.buildLight(brand: emeraldBrand);
          final dark = AppTheme.buildDark(brand: emeraldBrand);

          final lightExt = light.extension<DsColorTokens>()!;
          final darkExt = dark.extension<DsColorTokens>()!;

          expect(light.colorScheme.primary, emeraldBrand.c600);
          expect(lightExt.primary, emeraldBrand.c600);
          expect(lightExt.focusRing, emeraldBrand.c600);
          expect(lightExt.selected, emeraldBrand.c100);
          expect(lightExt.background, DsNeutralPalette.n50);

          expect(dark.colorScheme.primary, emeraldBrand.c400);
          expect(darkExt.primary, emeraldBrand.c400);
          expect(darkExt.selected, emeraldBrand.c800);
          expect(darkExt.background, DsNeutralPalette.n1000);
        },
      );

      testWidgets(
        'BuildContext extensions resolve AppTheme and safe fallbacks',
        (tester) async {
          late DsColorTokens resolvedDark;
          late DsTypographyTokens resolvedType;
          late DsLayoutTokens resolvedLayout;

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: ThemeMode.dark,
              home: Builder(
                builder: (context) {
                  resolvedDark = context.dsColors;
                  resolvedType = context.dsTypography;
                  resolvedLayout = context.dsLayout;
                  return const SizedBox.shrink();
                },
              ),
            ),
          );

          expect(resolvedDark.background, DsNeutralPalette.n1000);
          expect(resolvedType.bodyMd.fontFamily, 'Inter');
          expect(resolvedLayout.radiusControl, DsRadius.sm);

          // Fallback when mounted without AppTheme extensions.
          late DsColorTokens fallbackLight;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData.light(),
              themeAnimationDuration: Duration.zero,
              home: Builder(
                builder: (context) {
                  fallbackLight = context.dsColors;
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
          expect(fallbackLight.background, DsNeutralPalette.n50);
        },
      );
    },
  );
}
