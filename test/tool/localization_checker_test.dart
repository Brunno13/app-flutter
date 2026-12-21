import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_localizations.dart';

Catalog catalog(Map<String, String> messages) => {
  '@@locale': 'en',
  for (final entry in messages.entries) ...{
    entry.key: entry.value,
    '@${entry.key}': {
      'description': 'Description for ${entry.key}',
      'placeholders': {
        for (final name in placeholderNames(entry.value))
          name: {'type': name == 'seconds' ? 'int' : 'String'},
      },
    },
  },
};

void main() {
  test('requires both languages and a non-empty template', () {
    expect(
      checkCatalogs({
        'en': catalog({'title': 'Title'}),
      }, 'en'),
      contains('Missing required catalog: pt'),
    );
    expect(
      checkCatalogs({
        'pt': catalog({'title': 'Título'}),
      }, 'en'),
      contains('Missing template catalog: en'),
    );
    expect(
      checkCatalogs({'en': catalog({}), 'pt': catalog({})}, 'en'),
      contains('en: no messages'),
    );
  });

  for (final locale in ['en', 'pt']) {
    test('requires exactly the declared typed parameters in $locale', () {
      final catalogs = {
        'en': catalog({'greeting': 'Welcome, {name}!'}),
        'pt': catalog({'greeting': 'Olá, {name}!'}),
      };
      final metadata = catalogs[locale]!['@greeting'] as Map;
      metadata['placeholders'] = {
        'extra': {'type': 'String'},
        'name': {},
      };
      expect(
        checkCatalogs(catalogs, 'en'),
        containsAll([
          '$locale: "greeting" missing type for placeholder "name"',
          '$locale: "greeting" unused placeholder "extra"',
        ]),
      );
      metadata.remove('placeholders');
      expect(
        checkCatalogs(catalogs, 'en'),
        contains('$locale: "greeting" missing type for placeholder "name"'),
      );
      metadata['placeholders'] = {
        'name': {'type': 'int'},
      };
      expect(checkCatalogs(catalogs, 'en').single, contains('differs from'));
    });
  }

  test('accepts matching catalogs with matching placeholders', () {
    final problems = checkCatalogs({
      'en': catalog({
        'greeting': 'Welcome, {name}!',
        'retry': '{seconds, plural, one{1 second.} other{{seconds} seconds.}}',
      }),
      'pt': catalog({
        'greeting': 'Boas-vindas, {name}!',
        'retry':
            '{seconds, plural, one{1 segundo.} other{{seconds} segundos.}}',
      }),
    }, 'en');
    expect(problems, isEmpty);
  });

  test('reports missing and extra keys in both directions', () {
    final problems = checkCatalogs({
      'en': catalog({'onlyEn': 'A', 'shared': 'B'}),
      'pt': catalog({'onlyPt': 'A', 'shared': 'B'}),
    }, 'en');
    expect(
      problems,
      containsAll([
        'pt: missing key "onlyEn"',
        'pt: extra key "onlyPt" not in en',
      ]),
    );
  });

  test('reports empty translations and placeholder mismatches', () {
    final problems = checkCatalogs({
      'en': catalog({'greeting': 'Welcome, {name}!'}),
      'pt': catalog({'greeting': '   '}),
    }, 'en');
    expect(problems, contains('pt: empty or non-string message "greeting"'));

    final mismatched = checkCatalogs({
      'en': catalog({'greeting': 'Welcome, {name}!'}),
      'pt': catalog({'greeting': 'Boas-vindas, {user}!'}),
    }, 'en');
    expect(mismatched, hasLength(1));
    expect(mismatched.single, contains('placeholders'));
  });

  test('requires a description for every message', () {
    final problems = checkCatalogs({
      'en': {'@@locale': 'en', 'greeting': 'Welcome!'},
      'pt': {'@@locale': 'pt', 'greeting': 'Boas-vindas!'},
    }, 'en');
    expect(
      problems,
      containsAll([
        'en: missing description for "greeting"',
        'pt: missing description for "greeting"',
      ]),
    );
  });

  test('extracts placeholder names from simple and ICU forms', () {
    expect(placeholderNames('Welcome, {name}!'), {'name'});
    expect(
      placeholderNames(
        '{seconds, plural, =0{now.} one{1 second.} other{{seconds} seconds.}}',
      ),
      {'seconds'},
    );
  });
}
