import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('sanitizeAcceptLanguage', () {
    test('accepts safe single BCP 47 tags and trims whitespace', () {
      expect(sanitizeAcceptLanguage('en'), 'en');
      expect(sanitizeAcceptLanguage(' pt-BR '), 'pt-BR');
      expect(sanitizeAcceptLanguage('pt-Latn-BR'), 'pt-Latn-BR');
      expect(sanitizeAcceptLanguage('en-US'), 'en-US');
    });

    test('rejects empty, malformed, CRLF, list or overly long tags', () {
      for (final raw in <String?>[
        null,
        '',
        '   ',
        'pt-BR, en;q=0.9',
        'en\r\nX-Injected: true',
        'en;q=0.8',
        '123',
        'a',
        'a' * 36,
      ]) {
        expect(sanitizeAcceptLanguage(raw), isNull, reason: 'raw=$raw');
      }
    });
  });

  group('sanitizeAcceptLanguageHeader', () {
    test('accepts single tags and RFC 9110 language-range lists', () {
      expect(sanitizeAcceptLanguageHeader('en'), 'en');
      expect(sanitizeAcceptLanguageHeader(' pt-BR '), 'pt-BR');
      expect(
        sanitizeAcceptLanguageHeader('pt-BR, en;q=0.9, *;q=0.5'),
        'pt-BR, en;q=0.9, *;q=0.5',
      );
      expect(
        sanitizeAcceptLanguageHeader('pt-Latn-BR;Q=1.000'),
        'pt-Latn-BR;Q=1.000',
      );
      expect(sanitizeAcceptLanguageHeader('en; q=0.8'), 'en; q=0.8');
    });

    test(
      'rejects empty, malformed, CRLF, trailing commas or oversized values',
      () {
        for (final raw in <String?>[
          null,
          '',
          '   ',
          'en,',
          ',en',
          'en\r\nX-Injected: true',
          'en\npt-BR',
          'en;q=1.5',
          'en;q=0.',
          'en;foo=bar',
          '123',
          'a' * 129,
        ]) {
          expect(sanitizeAcceptLanguageHeader(raw), isNull, reason: 'raw=$raw');
        }
      },
    );
  });

  group('effectiveAcceptLanguage', () {
    test('returns sanitized provider tag or default en', () {
      expect(effectiveAcceptLanguage(() => ' pt-BR '), 'pt-BR');
      expect(effectiveAcceptLanguage(() => 'bad\r\nheader'), 'en');
      expect(effectiveAcceptLanguage(() => null), 'en');
      expect(effectiveAcceptLanguage(null), 'en');
    });
  });

  group('resolveApiLanguageTag', () {
    test('maps pt to pt-BR and everything else to en', () {
      expect(resolveApiLanguageTag('pt'), 'pt-BR');
      expect(resolveApiLanguageTag('PT'), 'pt-BR');
      expect(resolveApiLanguageTag(' pt '), 'pt-BR');
      expect(resolveApiLanguageTag('en'), 'en');
      expect(resolveApiLanguageTag('es'), 'en');
      expect(resolveApiLanguageTag('fr'), 'en');
      expect(resolveApiLanguageTag(null), 'en');
      expect(resolveApiLanguageTag(''), 'en');
    });
  });

  group('AppLanguage', () {
    test('normalizes initial value and reports only effective changes', () {
      final language = AppLanguage('invalid header\r\nvalue');
      expect(language.tag, 'en');

      expect(language.update('en'), isFalse);
      expect(language.update('pt-BR'), isTrue);
      expect(language.tag, 'pt-BR');
      expect(language.update('pt-BR'), isFalse);
      expect(language.update('bad\nvalue'), isTrue);
      expect(language.tag, 'en');
    });
  });
}
