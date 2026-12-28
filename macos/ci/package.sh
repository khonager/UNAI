#!/usr/bin/env bash
set -euo pipefail
[[ "$(uname -m)" == x86_64 && "$RUNNER_OS" == macOS ]]
export COPYFILE_DISABLE=1
bundle="UNAI.app"
id=de.khonager.unai.macos.dev
products=build/macos/Build/Products/Release
read -r version build < <(sed -nE 's/^version: ([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$/\1 \2/p' pubspec.yaml)
test -n "$version" && test -n "$build"
name="UNAI-$version-dev.$build-macOS-universal.zip"
tag="v$version-dev.$build-macos.$GITHUB_RUN_ID.$GITHUB_RUN_ATTEMPT"
mkdir -p build/mac-release
dist="$PWD/build/mac-release"
test ! -e "$dist/$name"
(cd "$products" && zip -qryX "$dist/$name" "$bundle")

# Test the bytes the catalog will install, without changing the extracted app.
unpack=$(mktemp -d "$RUNNER_TEMP/unai-unpack.XXXXXX")
unzip -q "$dist/$name" -d "$unpack"
app="$unpack/$bundle"
test -x "$app/Contents/MacOS/UNAI"
test -d "$app/Contents/Frameworks/App.framework/Resources/flutter_assets"
test -d "$app/Contents/Frameworks/FlutterMacOS.framework"
codesign --verify --deep --strict --all-architectures --verbose=2 "$app"
codesign -dv "$app" 2>&1 | grep -F 'Signature=adhoc'
codesign -d --entitlements :- "$app" > "$unpack/entitlements.plist"
python3 macos/ci/check-package.py "$dist/$name" "$app" "$version" "$build"
for file in "$app/Contents/MacOS/UNAI" \
    "$app/Contents/Frameworks/App.framework/App" \
    "$app/Contents/Frameworks/FlutterMacOS.framework/FlutterMacOS"; do
  lipo "$file" -verify_arch x86_64 arm64
  echo "$(basename "$file") architecture: $(lipo -archs "$file")"
done
xcrun swiftc macos/ci/verify-launch.swift -o "$unpack/verify-launch"
open -n "$app"
"$unpack/verify-launch" "$app"

# Observe rasterization with no screenshots or window-title access.
log="$unpack/first-frame.log"
UNAI_VERIFY_FRAME=1 "$app/Contents/MacOS/UNAI" > "$log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for tick in {1..45}; do
  kill -0 "$pid"
  if grep -Fq 'UNAI rendered its first frame' "$log"; then break; fi
  sleep 1
done
grep -F 'UNAI rendered its first frame' "$log"
kill -0 "$pid"
kill "$pid"
wait "$pid" || true
trap - EXIT
(cd "$dist" && shasum -a 256 "$name" > "$name.sha256")
hash=$(cut -d' ' -f1 "$dist/$name.sha256")
{
  echo "name=$name"
  echo "tag=$tag"
  echo "version=$version"
  echo "build=$build"
  echo "bundle_id=$id"
  echo "sha256=$hash"
  echo "size=$(stat -f %z "$dist/$name")"
} | tee -a "$GITHUB_OUTPUT"
