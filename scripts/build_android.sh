#!/usr/bin/env bash
set -euo pipefail

# Builds an Android release APK for the requested flavor (staging|production)
# using the declarative identity and artifact basename from ci/artifacts.env.

APP_ENV="${APP_ENV:-}"
case "$APP_ENV" in
  staging|production)
    ;;
  *)
    echo "ANDROID_BUILD_ENV=INVALID (expected staging or production)" >&2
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

OUTPUT_APK="./${ARTIFACT_BASENAME}-${APP_ENV}.apk"
OUTPUT_SHA="./${ARTIFACT_BASENAME}-${APP_ENV}.apk.sha256"
SOURCE_APK="build/app/outputs/flutter-apk/app-${APP_ENV}-release.apk"

echo "===== FLUTTER ANDROID RELEASE BUILD ($APP_ENV) ====="
flutter pub get --enforce-lockfile
dart run tool/configure_app.dart --check

BUILD_ARGS=(build apk --release --flavor "$APP_ENV")
if [ -n "${API_BASE_URL:-}" ]; then
  BUILD_ARGS+=(--dart-define="API_BASE_URL=${API_BASE_URL}")
fi

flutter "${BUILD_ARGS[@]}"

if [ ! -s "$SOURCE_APK" ]; then
  echo "ANDROID_RELEASE_ARTIFACT=FAIL (missing $SOURCE_APK)" >&2
  exit 1
fi

cp -f "$SOURCE_APK" "$OUTPUT_APK"
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$OUTPUT_APK" > "$OUTPUT_SHA"
else
  shasum -a 256 "$OUTPUT_APK" > "$OUTPUT_SHA"
fi

ls -lh "$OUTPUT_APK" "$OUTPUT_SHA"
cat "$OUTPUT_SHA"
echo "ANDROID_RELEASE_BUILD=PASS"
