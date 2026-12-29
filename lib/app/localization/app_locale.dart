import 'dart:ui';

import 'package:app_flutter/shared/domain/network/accept_language.dart';

/// Resolves the first supported locale matching the device preference order.
///
/// A later exact match must not outrank an earlier regional variant. Falls
/// back to the first supported locale (English in `app-flutter`).
Locale resolveSupportedLocale(
  List<Locale>? preferred,
  Iterable<Locale> supported,
) {
  for (final requested in preferred ?? const <Locale>[]) {
    final requestedCode = requested.languageCode.toLowerCase();
    for (final locale in supported) {
      if (locale.languageCode.toLowerCase() == requestedCode) return locale;
    }
  }
  return supported.first;
}

/// Resolves the canonical HTTP `Accept-Language` tag (`en` or `pt-BR`) for the
/// given OS preference list so server responses stay aligned with `gen_l10n`.
String apiLanguageForLocales(
  List<Locale>? preferred,
  Iterable<Locale> supported,
) => resolveApiLanguageTag(
  resolveSupportedLocale(preferred, supported).languageCode,
);
