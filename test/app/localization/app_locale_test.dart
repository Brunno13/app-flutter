import 'dart:ui';

import 'package:app_flutter/app/localization/app_locale.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const supported = AppLocalizations.supportedLocales;

  test(
    'resolveSupportedLocale preserves OS preference order with en fallback',
    () {
      expect(
        resolveSupportedLocale(const [
          Locale('pt', 'BR'),
        ], supported).languageCode,
        'pt',
      );
      expect(
        resolveSupportedLocale(const [
          Locale('pt', 'PT'),
        ], supported).languageCode,
        'pt',
      );
      expect(
        resolveSupportedLocale(const [
          Locale('es', 'ES'),
          Locale('pt', 'BR'),
          Locale('en', 'US'),
        ], supported).languageCode,
        'pt',
      );
      expect(
        resolveSupportedLocale(const [
          Locale('PT', 'BR'),
        ], supported).languageCode,
        'pt',
      );
      expect(
        resolveSupportedLocale(const [
          Locale('fr', 'FR'),
        ], supported).languageCode,
        'en',
      );
      expect(resolveSupportedLocale(const [], supported).languageCode, 'en');
      expect(resolveSupportedLocale(null, supported).languageCode, 'en');
    },
  );

  test('apiLanguageForLocales maps resolved locales to API tags', () {
    expect(
      apiLanguageForLocales(const [Locale('pt', 'BR')], supported),
      'pt-BR',
    );
    expect(
      apiLanguageForLocales(const [Locale('PT', 'BR')], supported),
      'pt-BR',
    );
    expect(
      apiLanguageForLocales(const [Locale('pt', 'PT')], supported),
      'pt-BR',
    );
    expect(
      apiLanguageForLocales(const [
        Locale('es', 'ES'),
        Locale('pt', 'BR'),
      ], supported),
      'pt-BR',
    );
    expect(apiLanguageForLocales(const [Locale('en', 'US')], supported), 'en');
    expect(apiLanguageForLocales(const [Locale('ja', 'JP')], supported), 'en');
    expect(apiLanguageForLocales(null, supported), 'en');
  });
}
