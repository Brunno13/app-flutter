#!/usr/bin/env bash
set -euo pipefail

# Downloads the ObjectBox native library required by host tests
# (`flutter test`) into `.objectbox-bin/`, verified with SHA-256.
#
# App builds receive the library through objectbox_flutter_libs; only host
# tests need this download. Run from the project root (the script also works
# when invoked from scripts/). CI runs the same script before the Flutter
# quality gate.

cd "$(dirname "$0")/.."

release_tag='v6.0.0-rc'
base_url="https://github.com/objectbox/objectbox-c/releases/download/${release_tag}"

case "$(uname -s)" in
  Darwin)
    asset='objectbox-macos-universal.zip'
    expected_sha256='46f669657923056b03a08da00f3ea834d52711209929f2f3e1333ee97c4b4113'
    lib_path='lib/libobjectbox.dylib'
    ;;
  MINGW*|MSYS*)
    [[ "$(uname -m)" == x86_64 ]] || { echo "Expected Windows x64 Git Bash" >&2; exit 1; }
    asset='objectbox-windows-x64.zip'
    expected_sha256='0837d987784f28668b80c2ea7e2f0e22aab78d7753e91b699721fa1517c65cf0'
    lib_path='lib/objectbox.dll'
    ;;
  Linux)
    case "$(uname -m)" in
      x86_64) asset='objectbox-linux-x64.tar.gz' ;;
      *)
        echo "Unsupported architecture: $(uname -m)" >&2
        exit 1
        ;;
    esac
    expected_sha256='31182a4a944b5b147cf952565e104642c28b16a27f98ccd78d9dae0d37d19902'
    lib_path='lib/libobjectbox.so'
    ;;
  *)
    echo "Unsupported operating system: $(uname -s)" >&2
    exit 1
    ;;
esac

mkdir -p .objectbox-bin
scratch=$(mktemp -d .objectbox-bin/download.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
download="$scratch/$asset"

curl --fail --location --silent --show-error \
  --retry 2 --connect-timeout 10 --max-time 300 \
  --output "$download" "${base_url}/${asset}"

# Verify the download before extracting anything.
if command -v sha256sum >/dev/null 2>&1; then
  printf '%s  %s\n' "$expected_sha256" "$download" | sha256sum -c - >/dev/null
else
  echo "$expected_sha256  $download" | shasum -a 256 -c - >/dev/null
fi

case "$asset" in
  *.zip)
    unzip -o -q "$download" "$lib_path" -d "$scratch"
    ;;
  *)
    tar -xzf "$download" -C "$scratch" "$lib_path"
    ;;
esac

mv "$scratch/$lib_path" ".objectbox-bin/$(basename "$lib_path")"

echo "OBJECTBOX_LIBRARY_VERIFIED=PASS .objectbox-bin/$(basename "$lib_path")"
