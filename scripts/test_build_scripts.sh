#!/usr/bin/env bash
set -euo pipefail

# Regression tests for scripts/build_android.sh, scripts/build_ios.sh,
# and Woodpecker workflow escaping / YAML validity (AFT-15).

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

echo "===== 1. SHELL SYNTAX ====="
bash -n scripts/build_android.sh
bash -n scripts/build_ios.sh
echo "SHELL_SYNTAX=PASS"

echo "===== 2. ENV GUARDS ====="
for script in scripts/build_android.sh scripts/build_ios.sh; do
  if APP_ENV="" bash "$script" >/dev/null 2>&1; then
    echo "FAIL: $script accepted empty APP_ENV" >&2
    exit 1
  fi
  if APP_ENV="invalid" bash "$script" >/dev/null 2>&1; then
    echo "FAIL: $script accepted invalid APP_ENV" >&2
    exit 1
  fi
done
echo "ENV_GUARDS=PASS"

echo "===== 3. MISSING ARTIFACTS CONFIG GUARD ====="
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
for script in scripts/build_android.sh scripts/build_ios.sh; do
  if (cd "$TMP_DIR" && APP_ENV="staging" bash "$REPO_ROOT/$script" >/dev/null 2>&1); then
    echo "FAIL: $script succeeded without ci/artifacts.env" >&2
    exit 1
  fi
done
echo "MISSING_CONFIG_GUARD=PASS"

echo "===== 4. WOODPECKER YAML & ESCAPING ====="
if command -v ruby >/dev/null 2>&1; then
  ruby -ryaml -e '
    Dir[".woodpecker/*.yml"].sort.each do |file|
      YAML.load_file(file)
    end
  '
fi
for wf in .woodpecker/quality-android.yml .woodpecker/build-ios.yml .woodpecker/release.yml; do
  # Reject unescaped ${VAR} (not preceded by $) unless it is a Woodpecker CI_* builtin.
  if grep -nE '(^|[^$])\$\{[A-Za-z_][A-Za-z0-9_]*\}' "$wf" | grep -vE '\$\{CI_[A-Z0-9_]+\}'; then
    echo "FAIL: unescaped Woodpecker variable found in $wf" >&2
    exit 1
  fi
done
for wf in .woodpecker/quality-android.yml .woodpecker/build-ios.yml; do
  grep -q 'from_secret: api_base_url_staging' "$wf"
  grep -q 'from_secret: api_base_url_production' "$wf"
done
grep -q 'from_secret: api_base_url_production' .woodpecker/release.yml
if grep -q 'from_secret: api_base_url_staging' .woodpecker/release.yml; then
  echo "FAIL: release.yml must not reference api_base_url_staging" >&2
  exit 1
fi
echo "WOODPECKER_VALIDATION=PASS"
echo "BUILD_SCRIPTS_TESTS=PASS"
