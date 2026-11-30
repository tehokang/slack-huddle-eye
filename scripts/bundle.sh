#!/usr/bin/env bash
# Build Huddle Eye and wrap it into "build/Huddle Eye.app".
#
# Usage: scripts/bundle.sh [debug|release]   (default: release)
#
# SIGN_IDENTITY set   -> sign with that certificate and the hardened runtime.
# SIGN_IDENTITY unset -> ad-hoc signature, for local use only.
# Prints the path of the app bundle.
set -euo pipefail

CONFIG="${1:-release}"
[[ "$CONFIG" == "debug" || "$CONFIG" == "release" ]] || { echo "usage: scripts/bundle.sh [debug|release]" >&2; exit 2; }

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# Release bundles are universal so they also run on Intel Macs.
ARCHS=()
[[ "$CONFIG" == "release" ]] && ARCHS=(--arch arm64 --arch x86_64)
swift build -c "$CONFIG" ${ARCHS[@]+"${ARCHS[@]}"} --product HuddleEye >&2
BIN_DIR="$(swift build -c "$CONFIG" ${ARCHS[@]+"${ARCHS[@]}"} --show-bin-path)"

APP="$ROOT/build/Huddle Eye.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$BIN_DIR/HuddleEye" "$APP/Contents/MacOS/HuddleEye"
cp "$ROOT/Resources/HuddleEye.icns" "$APP/Contents/Resources/HuddleEye.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP" >&2
else
  codesign --force --sign - "$APP" >&2
fi

echo "$APP"
