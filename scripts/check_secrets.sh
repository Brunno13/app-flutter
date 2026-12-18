#!/bin/sh
# Run from a clean, full checkout before generating build artifacts.
set -eu

fail() {
  echo "GITLEAKS_CHECK=FAIL reason=$1" >&2
  exit 1
}

[ -d .git ] || [ -f .git ] || fail repository
[ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = false ] || fail history
count=$(git rev-list --count HEAD 2>/dev/null) || fail history
[ "$count" -gt 0 ] || fail history
echo "GITLEAKS_HISTORY_COMMITS=$count"

# Use the pinned binary's built-in rules without local exceptions.
unset GITLEAKS_CONFIG GITLEAKS_CONFIG_TOML
for file in .gitleaks.toml .gitleaksignore; do
  if [ -e "$file" ] || [ -L "$file" ]; then
    fail unexpected_configuration
  fi
done
# Container builds may report the Git tag with its leading v.
version=$(gitleaks version 2>/dev/null) || fail version
case "$version" in
  8.30.1|v8.30.1) ;;
  *) fail version ;;
esac

# Diagnostics can contain sensitive context even with redaction.
umask 077
log=$(mktemp "${TMPDIR:-/tmp}/gitleaks.XXXXXXXX") || fail temporary_file
trap 'rm -f -- "$log"' EXIT
trap 'exit 1' HUP INT TERM

scan() {
  scope=$1
  shift
  result=0
  gitleaks "$@" --no-banner --no-color --redact=100 --ignore-gitleaks-allow \
    --exit-code=42 . >"$log" 2>&1 || result=$?
  case "$result" in
    0) ;;
    42) fail "${scope}_finding" ;;
    *) fail "${scope}_execution" ;;
  esac

  # Gitleaks 8.30.1 can return 0 after a Git error (upstream #2129).
  # Accept only informational records and a complete clean summary.
  awk -v scope="$scope" '
    { sub(/\r$/, "") }
    $2 != "INF" { bad = 1 }
    NF == 5 && $3 == "no" && $4 == "leaks" && $5 == "found" { clean++ }
    $4 == "commits" && $5 == "scanned." {
      counts++
      if (NF != 5 || $3 !~ /^[1-9][0-9]*$/) bad = 1
    }
    END { exit (bad || clean != 1 || (scope == "HISTORY" && counts != 1)) }
  ' "$log" || fail "${scope}_diagnostics"
  echo "GITLEAKS_$scope=PASS"
}

scan TREE dir
# Replay the scanner's Git command, including merge diffs, without helpers.
opts='--full-history -m --no-renames --no-ext-diff --no-textconv HEAD'
git -C . log -p -U0 $opts >/dev/null 2>"$log" || fail history_preflight
[ ! -s "$log" ] || fail history_preflight
scan HISTORY git --log-opts="$opts"
echo 'GITLEAKS_CHECK=PASS'
