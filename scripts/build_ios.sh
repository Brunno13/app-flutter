#!/usr/bin/env bash
set -euo pipefail

# Builds an unsigned iOS release bundle (.app) for the requested flavor
# (staging|production), packages it as a zip archive and writes its SHA-256.
# Requires a macOS host with Xcode installed.

APP_ENV="${APP_ENV:-}"
case "$APP_ENV" in
  staging|production)
    ;;
  *)
    echo "IOS_BUILD_ENV=INVALID (expected staging or production)" >&2
    exit 1
    ;;
esac

CONFIG_FILE="./ci/artifacts.env"
if [ ! -r "$CONFIG_FILE" ]; then
  echo "ARTIFACT_CONFIG=FAIL (missing $CONFIG_FILE)" >&2
  exit 1
fi

set -a
# shellcheck source=/dev/null
. "$CONFIG_FILE"
set +a

test -n "${ARTIFACT_BASENAME:-}"

OUTPUT_ZIP="$(pwd)/${ARTIFACT_BASENAME}-ios-${APP_ENV}.zip"
OUTPUT_SHA="$(pwd)/${ARTIFACT_BASENAME}-ios-${APP_ENV}.zip.sha256"
APP_BUNDLE="build/ios/iphoneos/Runner.app"

echo "===== FLUTTER IOS RELEASE BUILD ($APP_ENV, no-codesign) ====="
flutter pub get --enforce-lockfile
dart run tool/configure_app.dart --check

BUILD_ARGS=(build ios --release --flavor "$APP_ENV" --no-codesign)
if [ -n "${API_BASE_URL:-}" ]; then
  BUILD_ARGS+=(--dart-define="API_BASE_URL=${API_BASE_URL}")
fi

flutter "${BUILD_ARGS[@]}"

if [ ! -d "$APP_BUNDLE" ]; then
  echo "IOS_RELEASE_ARTIFACT=FAIL (missing $APP_BUNDLE)" >&2
  exit 1
fi

rm -f "$OUTPUT_ZIP" "$OUTPUT_SHA"
(
  cd build/ios/iphoneos
  zip -qry "$OUTPUT_ZIP" Runner.app
)

if [ ! -s "$OUTPUT_ZIP" ]; then
  echo "IOS_RELEASE_ARTIFACT=FAIL (empty $OUTPUT_ZIP)" >&2
  exit 1
fi

shasum -a 256 "$OUTPUT_ZIP" > "$OUTPUT_SHA"
ls -lh "$OUTPUT_ZIP" "$OUTPUT_SHA"
cat "$OUTPUT_SHA"
echo "IOS_RELEASE_BUILD=PASS"
