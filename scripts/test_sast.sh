#!/bin/sh
# Exercise the real gate in a disposable repository, never in the caller's index.
set -eu
umask 077
bin=${OPENGREP_BIN:-$(command -v opengrep)}
case "$bin" in
  /*) ;;
  *) bin="$PWD/$bin" ;;
esac
export OPENGREP_BIN="$bin"
work=$(mktemp -d "${TMPDIR:-/tmp}/sast-test.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$work/scripts" "$work/lib" "$work/test" "$work/tool"
cp scripts/check_sast.sh scripts/validate_sast.dart scripts/test_sast_uri.dart "$work/scripts/"
cp .opengrep.yml .opengrepignore "$work/"
cd "$work"
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_COMMON_DIR
git init -q
touch pubspec.yaml
echo 'void main() {}' > lib/main.dart
echo 'void safe() {}' > test/sample.dart
echo 'void check() {}' > tool/check.dart
for suffix in g config freezed; do
  echo "void generated() { md5.convert([]); }" > "lib/model.$suffix.dart"
done
git add -f lib test tool

expect_failure() {
  reason=$1
  shift
  if "$@" > check.log 2>&1 || ! grep -Fq "reason=$reason" check.log; then
    echo "SAST_TEST=FAIL expected=$reason" >&2
    exit 1
  fi
}

sh scripts/check_sast.sh
dart scripts/test_sast_uri.dart
cp .opengrepignore original.ignore
printf '\nlib/main.dart\n' >> .opengrepignore
expect_failure scope_mismatch sh scripts/check_sast.sh
mv original.ignore .opengrepignore
cp lib/main.dart original.dart
printf "void main() { Uri.parse('http://example.com'); } // nosemgrep\n" > lib/main.dart
expect_failure findings sh scripts/check_sast.sh
mv original.dart lib/main.dart
expect_failure binary_missing env OPENGREP_BIN=./missing sh scripts/check_sast.sh

# Test the report contract independently of the engine's exit status.
report='{"version":"2.1.0","results":[],"errors":[],"skipped_rules":[],"paths":{"scanned":["lib/main.dart","test/sample.dart","tool/check.dart"]}}'
printf '%s\n' "$report" > report.json
dart scripts/validate_sast.dart report.json
printf '%sbroken\n' "$report" > report.json
expect_failure invalid_report dart scripts/validate_sast.dart report.json
for key in errors skipped_rules; do
  echo "$report" | sed "s/\"$key\":\[\]/\"$key\":[{}]/" > report.json
  expect_failure "$key" dart scripts/validate_sast.dart report.json
done
echo "$report" | sed 's|tool/check.dart|lib/main.dart|' > report.json
expect_failure scope_mismatch dart scripts/validate_sast.dart report.json
sh scripts/check_sast.sh
echo 'SAST_TEST=PASS'
