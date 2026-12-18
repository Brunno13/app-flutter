#!/bin/sh
# AFT-7: blocking Trivy SCA gate for the Dart dependency lockfile.
# Run from a clean checkout root with a verified Trivy binary available
# via TRIVY_BIN or on PATH (CI downloads v0.77.0 linux/amd64 by SHA-256).
# New HIGH/CRITICAL findings not present in the reviewed baseline block;
# MEDIUM/LOW are diagnostic. Raw reports stay private and ephemeral.
set -eu

fail() {
  echo "TRIVY_CHECK=FAIL reason=$1" >&2
  exit 1
}

# Repository root, same contract as the other quality gates.
{ [ -f pubspec.yaml ] && [ -f pubspec.lock ] && [ -d lib ] && [ -d test ] && [ -d tool ]; } || fail repository_root
{ [ -d .git ] || [ -f .git ]; } || fail repository

# Pinned engine; the report contract (JSON shape, exit codes) is version-bound.
bin="${TRIVY_BIN:-}"
if [ -z "$bin" ]; then
  bin=$(command -v trivy 2>/dev/null) || fail binary_missing
fi
[ -n "$bin" ] && [ -x "$bin" ] || fail binary_missing
version=$("$bin" --version 2>/dev/null | sed -n 's/^Version: //p' | head -n 1) || fail binary_version
case "$version" in
  0.77.0|v0.77.0) ;;
  *) fail binary_version ;;
esac

# Reviewed baseline must exist and be non-empty (schema validated by Dart).
[ -s security/trivy-baseline.json ] || fail baseline_missing

# Diagnostics and reports can contain advisory text; keep them private.
umask 077
tmp=${TMPDIR:-/tmp}
work=$(mktemp -d "${tmp%/}/trivy.XXXXXXXX") || fail temporary_file
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM

# Scan the lockfile only; the pub parser reports every locked package.
# --exit-code 0 keeps the policy decision in the Dart validator, not Trivy.
# Do not inherit repository suppressions or TRIVY_* policy overrides.
printf '{}\n' > "$work/config.yaml"
: > "$work/empty.ignore"
rc=0
env -i PATH="$PATH" HOME="$HOME" TMPDIR="$tmp" \
  HTTPS_PROXY="${HTTPS_PROXY:-${https_proxy:-}}" HTTP_PROXY="${HTTP_PROXY:-${http_proxy:-}}" \
  NO_PROXY="${NO_PROXY:-${no_proxy:-}}" TRIVY_CACHE_DIR="${TRIVY_CACHE_DIR:-}" \
  "$bin" fs --config "$work/config.yaml" --ignorefile "$work/empty.ignore" \
  --scanners vuln --format json --list-all-pkgs \
  --output "$work/report.json" --skip-version-check --exit-code 0 \
  pubspec.lock >"$work/scan.out" 2>"$work/scan.err" || rc=$?
case "$rc" in
  0) ;;
  *) fail "execution_rc_$rc" ;;
esac

dart scripts/validate_trivy.dart "$work/report.json" security/trivy-baseline.json || fail scan_report
echo 'TRIVY_CHECK=PASS'
