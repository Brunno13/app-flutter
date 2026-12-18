// Standalone: this runs before Flutter resolves packages in CI.
import 'dart:convert';
import 'dart:io';

Never fail(String reason) {
  stderr.writeln('SAST_REPORT=FAIL reason=$reason');
  exit(1);
}

Set<String> authoredFiles() {
  final git = Process.runSync('git', [
    'ls-files',
    '-z',
    '--',
    'lib',
    'test',
    'tool',
  ], stdoutEncoding: utf8);
  if (git.exitCode != 0 || git.stderr != '') fail('git_files');
  final generated = RegExp(r'\.(g|config|freezed)\.dart$');
  final files = (git.stdout as String)
      .split('\x00')
      .where((path) => path.endsWith('.dart') && !generated.hasMatch(path))
      .toSet();
  if (files.isEmpty) fail('empty_scope');
  return files;
}

// Expected rule for each unsafe line in check_sast.sh, starting at line 2.
void checkProbe(List<dynamic> results, String path) {
  const tls = 'flutter-insecure-bad-certificate-callback';
  const hash = 'dart-weak-hash-md5-sha1';
  const http = 'dart-insecure-http-uri';
  const shell = 'dart-process-shell-execution';
  const rules = [
    tls,
    tls,
    hash,
    hash,
    http,
    http,
    http,
    shell,
    shell,
    shell,
    'flutter-webview-javascript-unrestricted',
  ];
  final expected = {for (final (index, rule) in rules.indexed) index + 2: rule};
  for (final result in results) {
    final line = result['start']['line'] as int;
    if (result['path'] != path ||
        !expected.containsKey(line) ||
        expected.remove(line) != result['check_id']) {
      fail('unexpected_probe_finding');
    }
  }
  if (expected.isNotEmpty) fail('missing_probe_finding');
}

void main(List<String> args) {
  final probe = args.length == 2 && args.last == '--probe';
  if (!probe && args.length != 1) fail('arguments');
  try {
    final file = File(args.first);
    final report = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    if (report['version'] != '2.1.0') fail('version');
    for (final key in ['errors', 'skipped_rules']) {
      if ((report[key] as List).isNotEmpty) fail(key);
    }
    final paths = (report['paths']['scanned'] as List).cast<String>();
    final dir = file.parent.path;
    final expected = probe
        ? {'$dir/probe.dart', '$dir/safe.dart'}
        : authoredFiles();
    if (paths.length != expected.length ||
        !paths.toSet().containsAll(expected)) {
      fail('scope_mismatch');
    }
    final results = report['results'] as List;
    if (probe) {
      checkProbe(results, '$dir/probe.dart');
    } else {
      if (results.isNotEmpty) fail('findings');
      stdout.writeln('SAST_SCAN=PASS files=${paths.length}');
    }
  } catch (_) {
    // Never expose report contents or parser diagnostics to public CI logs.
    fail('invalid_report');
  }
}
