#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${UNAI_DEV_KEYSTORE:?Set the path to the persistent UNAI development keystore}"
: "${UNAI_DEV_KEY_PASSWORD:?Set the UNAI development keystore password}"
[[ -f "$UNAI_DEV_KEYSTORE" ]] || { echo "Development keystore missing." >&2; exit 1; }
version=$(sed -nE 's/^version: ([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)$/\1-dev.\2/p' pubspec.yaml)
[[ -n "$version" ]] || { echo "Use a pubspec version of MAJOR.MINOR.PATCH+BUILD." >&2; exit 1; }
build=${version##*.}
if [[ -n "${GITHUB_REF_NAME:-}" && "${GITHUB_REF_TYPE:-}" == tag && "$GITHUB_REF_NAME" != "v$version" ]]; then
  echo "Tag must match v$version from pubspec.yaml." >&2
  exit 1
fi
flutter build apk --release --build-name "$version" --build-number "$build"
out=build/core
mkdir -p "$out"
apk="$out/UNAI-$version-universal.apk"
cp build/app/outputs/flutter-apk/app-release.apk "$apk"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Android SDK path required}}"
tools=$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
fingerprint=e52793ed6cc215cfff817560366dc1a3cb6c62a5f7de3c2d7b6e5b3ce5e007f9
certs=$("$tools/apksigner" verify --print-certs "$apk")
grep -Fxq "Signer #1 certificate SHA-256 digest: $fingerprint" <<< "$certs" || {
  echo "APK signer differs from the original UNAI development key." >&2; exit 1;
}
badging=$("$tools/aapt" dump badging "$apk")
expected="package: name='de.khonager.unai.dev' versionCode='$build' versionName='$version'"
[[ "$badging" == "$expected"* ]] || { echo "APK package or version differs from the Core release." >&2; exit 1; }
printf 'Built %s\n' "$apk"
