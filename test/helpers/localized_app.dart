import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Wraps [home] in a localized [MaterialApp] for widget tests.
///
/// Defaults to `en_US`; pass [locale] to exercise Portuguese variants.
/// Mirrors the delegate wiring of `App`, without forcing a locale when
/// [locale] is null (the test binding then decides, as on a device).
MaterialApp localizedApp({
  Widget? home,
  Locale? locale,
  TransitionBuilder? builder,
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: builder,
    home: home,
  );
}
