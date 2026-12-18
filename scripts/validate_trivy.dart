// Standalone: this runs before Flutter resolves packages in CI.
// Validates a Trivy filesystem JSON report for pubspec.lock and enforces the
// AFT-7 dependency policy: new HIGH/CRITICAL findings block unless they match
// the reviewed baseline exactly; MEDIUM/LOW are diagnostic. Raw reports and
// parser diagnostics are never exposed to public CI logs.
import 'dart:convert';
import 'dart:io';

Never fail(String reason) {
  stderr.writeln('TRIVY_REPORT=FAIL reason=$reason');
  exit(1);
}

// Locked package set (name -> version) parsed straight from pubspec.lock.
Map<String, String> lockedPackages(String path) {
  final result = <String, String>{};
  var inPackages = false;
  String? current;
  for (final line in File(path).readAsLinesSync()) {
    if (line.startsWith('packages:')) {
      inPackages = true;
      continue;
    }
    if (inPackages) {
      if (line.isNotEmpty && !line.startsWith(' ') && !line.startsWith('#')) {
        inPackages = false;
        continue;
      }
      final name = RegExp(r'^  (\S+):\s*$').firstMatch(line);
      if (name != null) {
        current = name.group(1);
        if (result.containsKey(current)) fail('invalid_lockfile');
        result[current!] = '';
        continue;
      }
      final version = RegExp(r'^    version:\s*"?(.*?)"?\s*$').firstMatch(line);
      if (version != null && current != null) {
        if (result[current] != '') fail('invalid_lockfile');
        result[current] = version.group(1)!;
      }
    }
  }
  if (result.isEmpty) fail('empty_lockfile');
  if (result.containsValue('')) fail('invalid_lockfile');
  return result;
}

typedef Finding = (String, String, String);

bool validDate(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    return false;
  }
  final date = DateTime.tryParse('${value}T00:00:00Z');
  return date != null &&
      date.year > 0 &&
      date.toIso8601String().startsWith(value);
}

bool identifier(String value) => RegExp(r'^[a-zA-Z0-9_.:+-]+$').hasMatch(value);

Map<Finding, String> readBaseline(String path) {
  final Object? data;
  try {
    data = jsonDecode(File(path).readAsStringSync());
  } on FormatException {
    fail('baseline_invalid');
  }
  if (data is! Map ||
      data['schemaVersion'] is! int ||
      data['schemaVersion'] != 1 ||
      !validDate(data['reviewedAt']) ||
      data['findings'] is! List) {
    fail('baseline_invalid');
  }
  final exceptions = <Finding, String>{};
  for (final entry in data['findings'] as List) {
    if (entry is! Map) fail('baseline_invalid');
    final id = entry['vulnerabilityID'];
    final pkg = entry['package'];
    final ver = entry['version'];
    final severity = entry['severity'];
    final reason = entry['reason'];
    if (id is! String ||
        !identifier(id) ||
        pkg is! String ||
        !identifier(pkg) ||
        ver is! String ||
        !identifier(ver) ||
        severity is! String ||
        !const {'HIGH', 'CRITICAL'}.contains(severity) ||
        reason is! String ||
        reason.trim().isEmpty ||
        !validDate(entry['reviewedAt'])) {
      fail('baseline_invalid');
    }
    final key = (id, pkg, ver);
    if (exceptions.containsKey(key)) fail('baseline_invalid');
    exceptions[key] = severity;
  }
  return exceptions;
}

void main(List<String> args) {
  if (args.length < 2 || args.length > 3) fail('arguments');
  try {
    final report =
        jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
    final baseline = readBaseline(args[1]);
    final lockPath = args.length == 3 ? args[2] : 'pubspec.lock';

    // Report structure: one pub result over the lockfile.
    final schema = report['SchemaVersion'];
    if (schema is! int || schema != 2) fail('invalid_report');
    final results = report['Results'];
    if (results is! List || results.length != 1) fail('invalid_report');
    final result = results.single;
    if (result is! Map) fail('invalid_report');
    final target = result['Target'];
    if (target != 'pubspec.lock') {
      fail('scope_mismatch');
    }
    if (result['Type'] != 'pub') fail('scope_mismatch');

    // Scope: the report must cover exactly the locked packages.
    final locked = lockedPackages(lockPath);
    final packages = result['Packages'];
    if (packages is! List) fail('invalid_report');
    final reported = <String, String>{};
    for (final p in packages) {
      if (p is! Map) fail('invalid_report');
      final name = p['Name'];
      final ver = p['Version'];
      if (name is! String || ver is! String) fail('invalid_report');
      if (reported.containsKey(name)) fail('scope_mismatch');
      reported[name] = ver;
    }
    if (reported.length != locked.length) fail('scope_mismatch');
    for (final name in locked.keys) {
      if (reported[name] != locked[name]) fail('scope_mismatch');
    }

    // Policy: block on unaccepted HIGH/CRITICAL, count diagnostics.
    // Trivy omits Vulnerabilities for clean results. A present field must be a list.
    final vulns = result.containsKey('Vulnerabilities')
        ? result['Vulnerabilities']
        : const [];
    if (vulns is! List) fail('invalid_report');
    final counts = {
      'CRITICAL': 0,
      'HIGH': 0,
      'MEDIUM': 0,
      'LOW': 0,
      'UNKNOWN': 0,
    };
    final unaccepted = <String>[];
    final matched = <Finding>{};
    for (final v in vulns) {
      if (v is! Map) fail('invalid_report');
      final id = v['VulnerabilityID'];
      final pkg = v['PkgName'];
      final ver = v['InstalledVersion'];
      final sev = v['Severity'];
      if (id is! String ||
          !identifier(id) ||
          pkg is! String ||
          !identifier(pkg) ||
          ver is! String ||
          !identifier(ver) ||
          sev is! String ||
          !counts.containsKey(sev)) {
        fail('invalid_report');
      }
      if (locked[pkg] != ver) fail('scope_mismatch');
      counts[sev] = counts[sev]! + 1;
      if (sev != 'HIGH' && sev != 'CRITICAL') continue;
      final key = (id, pkg, ver);
      if (baseline[key] == sev) {
        matched.add(key);
      } else {
        unaccepted.add('$sev $pkg@$ver $id');
      }
    }

    if (unaccepted.isNotEmpty) {
      stderr.writeln(
        'TRIVY_REPORT=FAIL reason=unaccepted_finding unaccepted=${unaccepted.length}',
      );
      for (final u in unaccepted) {
        stderr.writeln('TRIVY_UNACCEPTED $u');
      }
      exit(1);
    }
    // A baseline entry that matches nothing current is review debt.
    if (baseline.length != matched.length) fail('stale_baseline');
    stdout.writeln(
      'TRIVY_SCAN=PASS packages=${reported.length} '
      "critical=${counts['CRITICAL']} high=${counts['HIGH']} "
      "medium=${counts['MEDIUM']} low=${counts['LOW']} unknown=${counts['UNKNOWN']} "
      'baseline_accepted=${matched.length}',
    );
  } catch (_) {
    // Never expose report contents or parser diagnostics to public CI logs.
    fail('invalid_report');
  }
}
