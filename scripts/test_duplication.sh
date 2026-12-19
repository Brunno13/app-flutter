#!/usr/bin/env bash
set -euo pipefail

# AFT-8 regression for the duplication diagnostic. Exercises the real script
# in a disposable repository with synthetic fixtures; never touches the
# caller's index or working tree. Expected contract:
#   - distinct authored code passes with zero clones;
#   - an injected exact clone across two authored files is measured (the run
#     still passes: the gate is diagnostic, amount never blocks yet);
#   - a renamed clone (identical logic, different identifier) is detected:
#     the pinned engine in strict mode reports renamed clones;
#   - identical code inside *.g.dart files is excluded (generated sources);
#   - missing/wrong-version engines, empty scope and repository-local report
#     directories (root itself and relative paths included) fail with fixed
#     reasons.
umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/duplication-test.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM

mkdir -p "$work/repo/scripts" "$work/repo/lib" "$work/repo/test" "$work/repo/tool"
cp scripts/check_duplication.sh "$work/repo/scripts/"
cd "$work/repo"
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_COMMON_DIR
touch pubspec.yaml

# Shared fixture: a block long enough to pass the 50-token minimum.
clone_block() {
  cat <<'DART'
String renderDuplicationProbe(int index) {
  final buffer = StringBuffer();
  for (var i = 0; i < index; i++) {
    buffer.write('probe-$i ');
    if (i % 2 == 0) {
      buffer.write('even ');
    } else {
      buffer.write('odd ');
    }
  }
  var checksum = 0;
  for (final char in buffer.toString().codeUnits) {
    checksum = (checksum + char) % 97;
  }
  return '$checksum|${buffer.length}';
}
DART
}

# Distinct authored fixture: well above the token minimum on its own.
distinct_block() {
  cat <<'DART'
String renderDistinctProbe(int seed) {
  final values = List<int>.filled(seed % 7, seed);
  var total = 0;
  for (final value in values) {
    total += value * 3 - 1;
    if (total % 5 == 0) {
      total -= 2;
    } else if (total % 3 == 0) {
      total += 4;
    }
  }
  return 'seed-$seed-total-$total';
}
DART
}

run_gate() {
  # Usage: run_gate <expected-marker> <expected-rc> -- [env assignments...]
  local expected="$1" expected_rc="$2"
  shift 2
  local out rc=0
  out=$(env "$@" bash scripts/check_duplication.sh 2>&1) || rc=$?
  if [ "$rc" -ne "$expected_rc" ]; then
    echo "DUPLICATION_TEST=FAIL case=$case actual_rc=$rc expected_rc=$expected_rc" >&2
    echo "$out" >&2
    exit 1
  fi
  case "$out" in
    *"$expected"*) ;;
    *)
      echo "DUPLICATION_TEST=FAIL case=$case missing_marker=$expected" >&2
      echo "$out" >&2
      exit 1
      ;;
  esac
  echo "DUPLICATION_TEST_CASE=PASS $case"
}

# 1. Distinct authored files: diagnostic pass, zero clones. Structurally
# different functions, not merely renamed copies (the pinned jscpd default
# also reports renamed clones, so name-only variants would not be distinct).
case=distinct
cat > lib/alpha.dart <<'DART'
int classifyAndAccumulate(List<int> values, int threshold) {
  var accepted = 0;
  var rejected = 0;
  for (final value in values) {
    if (value > threshold) {
      accepted += value;
    } else if (value < -threshold) {
      rejected += value.abs();
    } else {
      accepted += value * 2;
    }
  }
  if (accepted == rejected) {
    return 0;
  }
  return accepted - rejected;
}
DART
cat > lib/beta.dart <<'DART'
String formatTableRows(List<String> labels, int width) {
  final rows = <String>[];
  for (final label in labels) {
    final padded = label.padRight(width);
    rows.add('| $padded |');
  }
  if (rows.isEmpty) {
    return '(empty)';
  }
  final border = '-' * (width + 4);
  return '$border\n${rows.join('\n')}\n$border';
}
DART
: > test/keep.dart
: > tool/keep.dart
run_gate 'DUPLICATION_CHECK=PASS' 0 --
grep -q 'clones=0' <<<"$(bash scripts/check_duplication.sh)" \
  || { echo 'DUPLICATION_TEST=FAIL case=distinct_zero_clones' >&2; exit 1; }
echo 'DUPLICATION_TEST_CASE=PASS distinct_zero_clones'

# 2. Injected exact clone across two authored files: measured, still pass.
case=injected_clone
rm -f lib/alpha.dart lib/beta.dart
clone_block > lib/dup_one.dart
clone_block > lib/dup_two.dart
out=$(bash scripts/check_duplication.sh) || { echo "$out" >&2; echo 'DUPLICATION_TEST=FAIL case=injected_clone_rc' >&2; exit 1; }
case "$out" in
  *'DUPLICATION_CHECK=PASS'*) ;;
  *) echo 'DUPLICATION_TEST=FAIL case=injected_clone_marker' >&2; echo "$out" >&2; exit 1 ;;
esac
case "$out" in
  *'clones=1 '*) ;;
  *) echo 'DUPLICATION_TEST=FAIL case=injected_clone_measured' >&2; echo "$out" >&2; exit 1 ;;
esac
echo 'DUPLICATION_TEST_CASE=PASS injected_clone'

# 2b. Renamed clone: identical logic, different identifier. The pinned engine
# in strict mode reports renamed clones, so the diagnostic stays sensitive to
# copies that only differ by names.
case=renamed_clone
rm -f lib/dup_one.dart lib/dup_two.dart
clone_block > lib/renamed_one.dart
clone_block | sed 's/renderDuplicationProbe/renderDuplicationRenamed/' \
  > lib/renamed_two.dart
out=$(bash scripts/check_duplication.sh) || { echo "$out" >&2; echo 'DUPLICATION_TEST=FAIL case=renamed_clone_rc' >&2; exit 1; }
case "$out" in
  *'DUPLICATION_CHECK=PASS'*) ;;
  *) echo 'DUPLICATION_TEST=FAIL case=renamed_clone_marker' >&2; echo "$out" >&2; exit 1 ;;
esac
case "$out" in
  *'clones=1 '*) ;;
  *) echo 'DUPLICATION_TEST=FAIL case=renamed_clone_measured' >&2; echo "$out" >&2; exit 1 ;;
esac
rm -f lib/renamed_one.dart lib/renamed_two.dart
echo 'DUPLICATION_TEST_CASE=PASS renamed_clone'

# 3. Identical code only inside generated files: excluded from the measure.
case=generated_excluded
rm -f lib/dup_one.dart lib/dup_two.dart
clone_block > lib/probe_a.g.dart
clone_block > lib/probe_b.config.dart
clone_block > lib/probe_c.freezed.dart
distinct_block | sed 's/Distinct/Gamma/; s/seed-/gamma-seed-/' > lib/gamma.dart
out=$(bash scripts/check_duplication.sh) || { echo "$out" >&2; echo 'DUPLICATION_TEST=FAIL case=generated_excluded_rc' >&2; exit 1; }
case "$out" in
  *'DUPLICATION_CHECK=PASS'*) ;;
  *) echo 'DUPLICATION_TEST=FAIL case=generated_excluded_marker' >&2; echo "$out" >&2; exit 1 ;;
esac
case "$out" in
  *'clones=0'*) ;;
  *) echo 'DUPLICATION_TEST=FAIL case=generated_excluded_measure' >&2; echo "$out" >&2; exit 1 ;;
esac
echo 'DUPLICATION_TEST_CASE=PASS generated_excluded'

case=dart_only
clone_block > test/one.js
cp test/one.js tool/two.js
run_gate 'sources=1 ' 0 --
rm test/one.js tool/two.js

# 4. Operational failures with fixed reasons.
case=missing_binary
rm -f lib/probe_a.g.dart lib/probe_b.config.dart lib/probe_c.freezed.dart lib/gamma.dart
run_gate 'DUPLICATION_CHECK=FAIL reason=binary_missing' 1 -- JSCPD_BIN=/nonexistent/jscpd

case=wrong_version
fake="$work/fake-jscpd"
printf '#!/bin/sh\necho 9.9.9\n' > "$fake"
chmod +x "$fake"
run_gate 'DUPLICATION_CHECK=FAIL reason=binary_version' 1 -- JSCPD_BIN="$fake"

# Exercise both binary resolution paths with the official version prefix.
cat > "$fake" <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then
  echo 'jscpd 5.4.4'
else
  exit 39
fi
SH
distinct_block > lib/version.dart
case=official_version
run_gate 'reason=execution_rc_39' 1 -- JSCPD_BIN="$fake"
cp "$fake" "$work/jscpd"
case=path_version
run_gate 'reason=execution_rc_39' 1 -- JSCPD_BIN= PATH="$work:$PATH"
cat > "$fake" <<'SH'
#!/bin/sh
if [ "$1" = --version ]; then
  echo 'jscpd 5.4.4'
  exit 0
fi
while [ "$1" != --output ]; do shift; done
mkdir -p "$2"
echo '{"statistics":' > "$2/duplication.json"
SH
case=malformed_report
run_gate 'reason=report_contract' 1 -- JSCPD_BIN="$fake"
rm lib/version.dart

case=empty_scope
empty="$work/empty-repo"
mkdir -p "$empty/scripts" "$empty/lib" "$empty/test" "$empty/tool"
cp scripts/check_duplication.sh "$empty/scripts/"
cd "$empty"
touch pubspec.yaml
run_gate 'DUPLICATION_CHECK=FAIL reason=empty_scope' 1 --
cd "$work/repo"

case=report_dir_inside_repository
run_gate 'DUPLICATION_CHECK=FAIL reason=report_dir_inside_repository' 1 -- "JSCPD_REPORT_DIR=$PWD/kept"

case=report_dir_repo_root
run_gate 'DUPLICATION_CHECK=FAIL reason=report_dir_inside_repository' 1 -- "JSCPD_REPORT_DIR=$PWD"

case=report_dir_relative
run_gate 'DUPLICATION_CHECK=FAIL reason=report_dir_not_absolute' 1 -- JSCPD_REPORT_DIR=kept-relative

# 5. Private preservation outside the repository.
case=report_preserved
distinct_block > lib/preserved.dart
kept="$work/kept-report"
run_gate 'DUPLICATION_CHECK=PASS' 0 -- "JSCPD_REPORT_DIR=$kept"
[ -s "$kept/duplication.json" ] \
  || { echo 'DUPLICATION_TEST=FAIL case=report_preserved_missing' >&2; exit 1; }

# Replacing a symlink must leave its repository target untouched. Replacing
# an existing public file must discard its permissions as well as its content.
check_replacement() {
  local name="$1" out
  out=$(JSCPD_REPORT_DIR="$kept" bash scripts/check_duplication.sh)
  [[ "$out" == *'DUPLICATION_CHECK=PASS'* ]] || exit 1
  python3 - "$kept/duplication.json" <<'PYTHON'
import json
import os
import stat
import sys

info = os.lstat(sys.argv[1])
if not stat.S_ISREG(info.st_mode) or stat.S_IMODE(info.st_mode) != 0o600:
    sys.exit("Expected a regular report with mode 0600")
with open(sys.argv[1], encoding="utf-8") as stream:
    if json.load(stream)["statistics"]["total"]["sources"] != 1:
        sys.exit("Expected a fresh report")
PYTHON
  cmp "$work/expected" sentinel.txt
  echo "DUPLICATION_TEST_CASE=PASS $name"
}

printf 'unchanged\n' > sentinel.txt
cp sentinel.txt "$work/expected"
rm "$kept/duplication.json"
ln -s "$PWD/sentinel.txt" "$kept/duplication.json"
check_replacement report_symlink

printf 'old report\n' > "$kept/duplication.json"
chmod 0644 "$kept/duplication.json"
check_replacement report_mode_0600

echo 'DUPLICATION_TEST=PASS'
