#!/usr/bin/env bash
# Run from a checkout with Godot 4.7.2, matching templates, JDK and Android SDK.
set -euo pipefail
cd "$(dirname "$0")/.."
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Set ANDROID_HOME to the Android SDK}}"
: "${JAVA_HOME:?Set JAVA_HOME to a JDK}"
mode="${1:-debug}"
case "$mode" in
  debug) ;;
  release)
    : "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?Missing release keystore path}"
    : "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?Missing release alias}"
    : "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?Missing release password}"
    test -s "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH"
    ;;
  *) echo "Usage: tools/build.sh debug|release" >&2; exit 2 ;;
esac
sdk="$ANDROID_HOME/build-tools/36.0.0"
out="$PWD/build/dhaka-$mode.apk"
mkdir -p build
godot --version | grep -F '4.7.2.stable'
trap 'rm -f game/update-build.json' EXIT
python3 tools/release_feed.py "$mode"
godot --headless --path game --import
godot --headless --path game "--export-$mode" Android "$out"
"$sdk/apksigner" verify --verbose "$out"
"$sdk/zipalign" -c 4 "$out"
"$sdk/aapt" dump badging "$out" >"build/$mode-badging.txt"
grep -Fx "native-code: 'arm64-v8a'" "build/$mode-badging.txt"
"$sdk/aapt" dump xmltree "$out" AndroidManifest.xml >"build/$mode-manifest.txt"
grep -E 'android:allowBackup.*\(type 0x12\)0x0$' "build/$mode-manifest.txt"
if [[ "$mode" == release ]]; then
  python3 tests/release_integrity.py "$out" "build/$mode-manifest.txt"
fi
python3 tests/verify_apk.py "$out"
if [[ "$mode" == release ]]; then python3 tools/release_feed.py sign; fi
(cd build && sha256sum "dhaka-$mode.apk" >"dhaka-$mode.apk.sha256")
