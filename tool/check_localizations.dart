import 'dart:convert';
import 'dart:io';

/// Validates the ARB catalogs in lib/l10n (AFT-27).
///
/// Every message must exist in the template and in every other catalog,
/// carry a non-empty translation and a description, and use the same
/// placeholders. Runs without Flutter so the quality gate can catch a
/// missing or incompatible translation before generation.
typedef Catalog = Map<String, dynamic>;

bool isMessageKey(String key) => !key.startsWith('@');

Set<String> placeholderNames(String value) {
  final names = <String>{};
  // Simple placeholders: {name}. The ICU form {name, plural, ...} is
  // matched by the same pattern (the name precedes the comma).
  for (final match in RegExp(
    r'\{([A-Za-z_][A-Za-z0-9_]*)(?=[},])',
  ).allMatches(value)) {
    names.add(match.group(1)!);
  }
  return names;
}

/// Returns every parity problem found, including missing required languages.
List<String> checkCatalogs(Map<String, Catalog> catalogs, String template) {
  final problems = <String>[];
  final base = catalogs[template];
  if (base == null) return ['Missing template catalog: $template'];
  for (final language in const ['en', 'pt']) {
    if (!catalogs.containsKey(language)) {
      problems.add('Missing required catalog: $language');
    }
  }

  final baseKeys = base.keys.where(isMessageKey).toSet();
  if (baseKeys.isEmpty) problems.add('$template: no messages');
  for (final entry in catalogs.entries) {
    final locale = entry.key;
    final catalog = entry.value;
    final keys = catalog.keys.where(isMessageKey).toSet();
    for (final key in baseKeys.difference(keys)) {
      problems.add('$locale: missing key "$key"');
    }
    for (final key in keys.difference(baseKeys)) {
      problems.add('$locale: extra key "$key" not in $template');
    }
    for (final key in keys.intersection(baseKeys)) {
      final value = catalog[key];
      final metadata = catalog['@$key'];
      final description = metadata is Map ? metadata['description'] : null;
      if (description is! String || description.trim().isEmpty) {
        problems.add('$locale: missing description for "$key"');
      }
      if (value is! String || value.trim().isEmpty) {
        problems.add('$locale: empty or non-string message "$key"');
        continue;
      }

      final names = placeholderNames(value);
      final source = base[key];
      if (locale != template && source is String) {
        final expected = placeholderNames(source);
        if (names.length != expected.length || !names.containsAll(expected)) {
          problems.add(
            '$locale: "$key" placeholders $names differ from $template $expected',
          );
        }
      }

      final declarations = metadata is Map ? metadata['placeholders'] : null;
      if (declarations != null && declarations is! Map) {
        problems.add('$locale: invalid placeholders for "$key"');
        continue;
      }
      final declared = declarations is Map ? declarations : const {};
      for (final name in declared.keys.where((name) => !names.contains(name))) {
        problems.add('$locale: "$key" unused placeholder "$name"');
      }
      for (final name in names) {
        final type = _typeOf(declared[name]);
        if (type == null) {
          problems.add('$locale: "$key" missing type for placeholder "$name"');
          continue;
        }
        final templateMetadata = base['@$key'];
        final baseDeclarations = templateMetadata is Map
            ? templateMetadata['placeholders']
            : null;
        final expected = baseDeclarations is Map
            ? _typeOf(baseDeclarations[name])
            : null;
        if (expected != null && type != expected) {
          problems.add(
            '$locale: "$key" placeholder "$name" type $type differs from $template $expected',
          );
        }
      }
    }
  }
  return problems..sort();
}

String? _typeOf(Object? declaration) {
  final type = declaration is Map ? declaration['type'] : null;
  return type is String && type.trim().isNotEmpty ? type : null;
}

void main(List<String> args) {
  try {
    final directory = Directory(args.isEmpty ? 'lib/l10n' : args.single);
    if (!directory.existsSync()) {
      throw FormatException(
        'Missing localization directory: ${directory.path}',
      );
    }
    final catalogs = <String, Catalog>{};
    final files =
        directory
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.arb'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Catalog) {
        throw const FormatException('ARB file must contain a JSON object');
      }
      final locale = decoded['@@locale'];
      if (locale is! String || locale.isEmpty) {
        throw FormatException('ARB file lacks @@locale: ${file.path}');
      }
      if (catalogs.containsKey(locale)) {
        throw FormatException('Duplicate catalog for locale: $locale');
      }
      catalogs[locale] = decoded;
    }
    if (catalogs.isEmpty) throw const FormatException('No ARB catalogs found');
    final problems = checkCatalogs(catalogs, 'en');
    if (problems.isNotEmpty) {
      for (final problem in problems) {
        stderr.writeln('LOCALIZATION_CHECK=FAIL: $problem');
      }
      exitCode = 1;
      return;
    }
    stdout.writeln('LOCALIZATION_CHECK=PASS');
  } on Exception catch (error) {
    stderr.writeln('LOCALIZATION_CHECK=FAIL: $error');
    exitCode = 1;
  }
}
