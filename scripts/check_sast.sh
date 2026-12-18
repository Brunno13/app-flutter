#!/bin/sh
# AFT-6: blocking Opengrep SAST for authored Dart/Flutter sources.
# Run from a clean checkout root with a verified Opengrep binary available
# via OPENGREP_BIN or on PATH (CI downloads v2.1.0 linux/amd64 by SHA-256).
# Any finding, parse error, skipped rule, empty scope or operational failure
# blocks; raw reports stay private and ephemeral.
set -eu

fail() {
  echo "SAST_CHECK=FAIL reason=$1" >&2
  exit 1
}

# Repository root, same contract as the other quality gates.
{ [ -f pubspec.yaml ] && [ -d lib ] && [ -d test ] && [ -d tool ]; } || fail repository_root
{ [ -d .git ] || [ -f .git ]; } || fail repository


# Pinned engine; the wrapper contract (JSON shape, exit codes) is version-bound.
bin="${OPENGREP_BIN:-}"
if [ -z "$bin" ]; then
  bin=$(command -v opengrep 2>/dev/null) || fail binary_missing
fi
[ -n "$bin" ] && [ -x "$bin" ] || fail binary_missing
version=$("$bin" --version 2>/dev/null) || fail binary_version
case "$version" in
  2.1.0|v2.1.0) ;;
  *) fail binary_version ;;
esac

[ -s .opengrep.yml ] || fail rules_missing
[ -s .opengrepignore ] || fail ignore_missing

# Diagnostics and reports can contain code context; keep them private.
umask 077
tmp=${TMPDIR:-/tmp}
work=$(mktemp -d "${tmp%/}/sast.XXXXXXXX") || fail temporary_file
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM

# Exercise every rule and safe counterparts. Fixtures are never executed.
# A suppression on the first example must not hide its finding.
cat > "$work/probe.dart" <<'DART'
void probe(dynamic client, dynamic controller) {
  client.badCertificateCallback = (cert, host, port) => true; // nosemgrep
  client.badCertificateCallback = (cert, host, port) { return true; };
  md5.convert([]);
  sha1.convert([]);
  Uri.parse('http://localhost.example.com');
  Uri.parse("http://127.0.0.10");
  Uri.parse('http://example.com');
  Process.run('test', [], runInShell: true);
  Process.start('test', [], runInShell: true);
  Process.runSync('test', [], runInShell: true);
  controller.setJavaScriptMode(JavaScriptMode.unrestricted);
}
DART
cat > "$work/safe.dart" <<'DART'
void safe(dynamic client, dynamic controller) {
  client.badCertificateCallback = (cert, host, port) => false;
  sha256.convert([]);
  Uri.parse('https://example.com');
  Uri.parse('http://localhost:8080/');
  Uri.parse("http://127.0.0.1");
  Process.run('test', [], runInShell: false);
  controller.setJavaScriptMode(JavaScriptMode.disabled);
}
DART

scan() {
  report=$1
  shift
  rc=0
  "$bin" scan --config .opengrep.yml --disable-nosem --error --json \
    --output "$work/$report.json" "$@" \
    >"$work/$report.out" 2>"$work/$report.err" || rc=$?
}

scan probe "$work/probe.dart" "$work/safe.dart"
[ "$rc" -eq 1 ] || fail probe_execution
dart scripts/validate_sast.dart "$work/probe.json" --probe || fail probe_report
echo 'SAST_PROBE=PASS'

scan report --semgrepignore-filename .opengrepignore lib test tool
case "$rc" in
  0) ;;
  1) fail findings ;;
  *) fail "execution_rc_$rc" ;;
esac
dart scripts/validate_sast.dart "$work/report.json" || fail scan_report
echo 'SAST_CHECK=PASS'
