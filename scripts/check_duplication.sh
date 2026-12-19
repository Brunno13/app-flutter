#!/usr/bin/env bash
set -euo pipefail

# AFT-8: diagnostic duplication measurement for authored Dart code (jscpd).
# Scans lib, test and tool, excluding generated sources (*.g.dart,
# *.config.dart, *.freezed.dart). Diagnostic only: the duplication amount
# never fails the run and no threshold policy is set yet (issue #14: measure
# first, promote only with reviewed justification). Operational problems
# (missing or wrong-version engine, empty scope, engine errors) fail with a
# reason. The JSON report contains code fragments: it stays private. Without
# JSCPD_REPORT_DIR it is removed with the scratch directory; with the variable
# set it is preserved there (outside the repository) for inspection.
#
# Engine resolution, same contract as the other gates: JSCPD_BIN (must report
# the pinned version), jscpd on PATH (same version gate), or the pinned npm
# package through npx (Node.js >= 18; the first run downloads the package).

JSCPD_PINNED_VERSION="5.4.4"

fail() {
  echo "DUPLICATION_CHECK=FAIL reason=$1" >&2
  exit 1
}

# Repository root, same contract as the other quality gates.
{ [ -f pubspec.yaml ] && [ -d lib ] && [ -d test ] && [ -d tool ]; } || fail repository_root
repo_root=$(pwd -P)
command -v python3 >/dev/null || fail python_unavailable
umask 077

# Resolve the engine before touching the scratch space.
jscpd_bin="${JSCPD_BIN:-}"
if [ -n "$jscpd_bin" ]; then
  { [ -f "$jscpd_bin" ] && [ -x "$jscpd_bin" ]; } || fail binary_missing
elif command -v jscpd >/dev/null 2>&1; then
  jscpd_bin=$(command -v jscpd)
fi
if [ -n "$jscpd_bin" ]; then
  version=$("$jscpd_bin" --version 2>/dev/null) || fail binary_version
  case "${version%$'\r'}" in
    "$JSCPD_PINNED_VERSION"|"v$JSCPD_PINNED_VERSION"|"jscpd $JSCPD_PINNED_VERSION") ;;
    *) fail binary_version ;;
  esac
  jscpd_runner() { "$jscpd_bin" "$@"; }
elif command -v npx >/dev/null 2>&1; then
  jscpd_runner() { npx --yes "jscpd@$JSCPD_PINNED_VERSION" "$@"; }
else
  fail binary_missing
fi

# Scope guard: the scan must keep at least one authored Dart file after the
# generated-source exclusions, otherwise the run would prove nothing.
authored=$(find lib test tool -type f -name '*.dart' \
  ! -name '*.g.dart' ! -name '*.config.dart' ! -name '*.freezed.dart' \
  | wc -l | tr -d ' ')
[ "$authored" -ge 1 ] || fail empty_scope

# Optional private preservation of the report. Refuse relative paths (they
# would resolve inside the repository) and repository paths — the root itself
# included — so a fragment-bearing report can never land in the tracked tree
# by accident; resolve symlinks and re-check after creation.
report_dir="${JSCPD_REPORT_DIR:-}"
if [ -n "$report_dir" ]; then
  case "$report_dir" in
    /*) ;;
    *) fail report_dir_not_absolute ;;
  esac
  case "$report_dir" in
    "$repo_root"|"$repo_root"/*) fail report_dir_inside_repository ;;
  esac
  mkdir -p "$report_dir" 2>/dev/null || fail report_dir
  report_dir=$(cd "$report_dir" && pwd -P) || fail report_dir
  case "$report_dir" in
    "$repo_root"|"$repo_root"/*) fail report_dir_inside_repository ;;
  esac
fi

# Diagnostics and reports can contain code context; keep them private.
tmp=${TMPDIR:-/tmp}
work=$(mktemp -d "${tmp%/}/duplication.XXXXXXXX") || fail temporary_file
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM

# Threshold stays neutral (100) on purpose: measurement precedes any policy
# decision. --exit-code is not passed. Engine defaults (min-lines, max-size)
# are version-bound to the pin. gitignore handling is disabled so results do
# not depend on local ignore state.
rc=0
jscpd_runner lib test tool \
  --format dart \
  --mode strict \
  --min-tokens 50 \
  --threshold 100 \
  --fail-on-empty \
  --ignore '**/*.g.dart,**/*.config.dart,**/*.freezed.dart' \
  --reporters json \
  --output "$work/report" \
  --report-name duplication \
  --no-gitignore \
  --no-colors \
  >"$work/jscpd.out" 2>"$work/jscpd.err" || rc=$?
case "$rc" in
  0) ;;
  1)
    # The pinned engine's empty-analysis wording is stable; surface it as the
    # explicit scope reason instead of a bare execution code.
    if grep -q 'analyzed no files' "$work/jscpd.err" 2>/dev/null; then
      fail empty_scope
    fi
    fail "execution_rc_$rc" ;;
  *) fail "execution_rc_$rc" ;;
esac

report="$work/report/duplication.json"
[ -s "$report" ] || fail report_missing

python3 - "$report" <<'PYTHON' || fail report_contract
import json
import sys

try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        stats = json.load(stream)["statistics"]
    total = stats["total"]
    if set(stats["formats"]) != {"dart"}:
        sys.exit(1)
    for key in ("sources", "lines", "clones", "duplicatedLines"):
        if type(total[key]) is not int or total[key] < 0:
            sys.exit(1)
    if not total["sources"] or not total["lines"]:
        sys.exit(1)
    if type(total["percentage"]) not in (int, float) or not 0 <= total["percentage"] <= 100:
        sys.exit(1)
except (OSError, ValueError, KeyError, TypeError):
    sys.exit(1)

print("DUPLICATION_MEASURED sources={sources} lines={lines} clones={clones} "
      "duplicated_lines={duplicatedLines} percentage={percentage:.2f}".format(**total))
PYTHON

if [ -n "$report_dir" ]; then
  # Publish a new private inode atomically. Never open the old destination,
  # which may be a symlink or have permissions inherited from an earlier run.
  python3 - "$report" "$report_dir" <<'PYTHON' || fail report_dir
import os
import shutil
import sys
import tempfile

try:
    report = os.path.abspath(sys.argv[1])
    os.chdir(sys.argv[2])
    if os.getcwd() != sys.argv[2]:
        sys.exit(1)
    fd, temporary = tempfile.mkstemp(dir=".", prefix=".duplication-")
    try:
        with os.fdopen(fd, "wb") as output, open(report, "rb") as source:
            os.fchmod(output.fileno(), 0o600)
            shutil.copyfileobj(source, output)
        os.replace(temporary, "duplication.json")
    except BaseException:
        os.unlink(temporary)
        raise
except OSError:
    sys.exit(1)
PYTHON
  echo "DUPLICATION_REPORT=preserved at $report_dir (private)"
else
  echo 'DUPLICATION_REPORT=private-ephemeral set JSCPD_REPORT_DIR to preserve'
fi
echo 'DUPLICATION_CHECK=PASS'
