// Run only inside the disposable repository created by test_sast.sh.
import 'dart:convert';
import 'dart:io';

void main() {
  const external = [
    'example.invalid',
    'localhost.example.invalid',
    '127.0.0.1.example.invalid',
  ];
  const local = [
    'localhost',
    '127.0.0.1',
    'localhost:8080/path',
    '127.0.0.1:8080/path',
  ];
  final lines = ['void urls() {'];
  final expected = <int>{};
  for (final delimiter in ["'", '"', "'''", '"""']) {
    for (final prefix in ['', 'r']) {
      for (final host in [...external, ...local]) {
        lines.add('  Uri.parse($prefix${delimiter}http://$host$delimiter);');
        if (external.contains(host)) expected.add(lines.length);
      }
    }
  }
  lines.add('}');
  const fixture = 'uri_literals.dart';
  File(fixture).writeAsStringSync(lines.join('\n'));
  final scan = Process.runSync(Platform.environment['OPENGREP_BIN']!, [
    'scan',
    '--config',
    '.opengrep.yml',
    '--disable-nosem',
    '--error',
    '--json',
    fixture,
  ]);
  if (scan.exitCode != 1) throw StateError('Expected HTTP findings');
  final report = jsonDecode(scan.stdout as String);
  if ((report['errors'] as List).isNotEmpty ||
      (report['skipped_rules'] as List).isNotEmpty) {
    throw StateError('Incomplete URI scan');
  }
  final count = expected.length;
  for (final result in report['results'] as List) {
    final line = result['start']['line'] as int;
    if (result['check_id'] != 'dart-insecure-http-uri' ||
        result['path'] != fixture ||
        !expected.remove(line)) {
      throw StateError('Unexpected URI finding on line $line');
    }
  }
  if (expected.isNotEmpty) {
    throw StateError('Missing URI findings on lines $expected');
  }
  stdout.writeln(
    'SAST_URI_TEST=PASS cases=${lines.length - 2} findings=$count',
  );
}
