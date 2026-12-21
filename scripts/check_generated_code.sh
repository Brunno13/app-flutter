#!/usr/bin/env bash
set -euo pipefail

# Run after flutter pub get --enforce-lockfile. Update dependencies separately.
# Generate offline without cached outputs and compare against local edits.
scratch=$(mktemp -d "${TMPDIR:-/tmp}/flutter-codegen.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
trap 'echo "GENERATED_CODE_CHECK=FAIL: generation or setup failed" >&2' ERR

cp pubspec.yaml pubspec.lock analysis_options.yaml "$scratch/"
if [[ -f l10n.yaml ]]; then
  cp l10n.yaml "$scratch/"
fi
if [[ -f build.yaml ]]; then
  cp build.yaml "$scratch/"
fi
cp -R lib test "$scratch/"
find "$scratch/lib" "$scratch/test" -type f \
  \( -name '*.g.dart' -o -name '*.config.dart' \) -delete
# Regenerate localizations from the ARB catalogs and compare, like the
# build_runner outputs below, so a stale AppLocalizations fails the gate.
find "$scratch/lib/l10n" -type f -name 'app_localizations*.dart' -delete

(
  cd "$scratch"
  flutter pub get --offline --enforce-lockfile
  flutter gen-l10n
  dart run build_runner build
)

drift=0
for source in lib test; do
  diff -qr "$source" "$scratch/$source" || drift=1
done
if [[ $drift == 1 ]]; then
  echo 'GENERATED_CODE_CHECK=FAIL: run flutter gen-l10n and dart run build_runner build, then review the files above' >&2
  exit 1
fi

echo 'GENERATED_CODE_CHECK=PASS'
