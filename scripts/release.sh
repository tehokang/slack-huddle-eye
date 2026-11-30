#!/usr/bin/env bash
# Build, sign, notarize and package Huddle Eye for distribution.
#
# Usage: scripts/release.sh <version> [--publish]
#
# Required environment:
#   SIGN_IDENTITY     "Developer ID Application: <name> (<team id>)"
#   NOTARY_KEY        path to the App Store Connect API key (.p8)
#   NOTARY_KEY_ID     key ID of that key
#   NOTARY_ISSUER     issuer ID of that key
#
# Output: build/HuddleEye-<version>.zip (signed, notarized, stapled) and its SHA-256.
# --publish also creates the GitHub release v<version> with that zip (needs gh).
set -euo pipefail

VERSION="${1:-}"
PUBLISH="${2:-}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "usage: scripts/release.sh <version> [--publish]" >&2; exit 2; }
[[ -z "$PUBLISH" || "$PUBLISH" == "--publish" ]] || { echo "unknown option: $PUBLISH" >&2; exit 2; }

for name in SIGN_IDENTITY NOTARY_KEY NOTARY_KEY_ID NOTARY_ISSUER; do
  [[ -n "${!name:-}" ]] || { echo "$name is not set" >&2; exit 2; }
done
[[ "$SIGN_IDENTITY" == "Developer ID Application:"* ]] || {
  echo "SIGN_IDENTITY must be a Developer ID Application certificate" >&2; exit 2; }
[[ -f "$NOTARY_KEY" ]] || { echo "NOTARY_KEY not found: $NOTARY_KEY" >&2; exit 2; }

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

PLIST="$ROOT/Resources/Info.plist"
PLIST_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
[[ "$PLIST_VERSION" == "$VERSION" ]] || {
  echo "Resources/Info.plist says $PLIST_VERSION, not $VERSION" >&2; exit 1; }

swift test
SIGN_IDENTITY="$SIGN_IDENTITY" scripts/bundle.sh release >/dev/null

APP="$ROOT/build/Huddle Eye.app"
ZIP="$ROOT/build/HuddleEye-$VERSION.zip"
[[ -d "$APP" ]] || { echo "bundle not found: $APP" >&2; exit 1; }

codesign --verify --strict --deep "$APP"

# Notarization takes a zip; the ticket is then stapled to the app and the app zipped again.
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
xcrun notarytool submit "$ZIP" \
  --key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER" --wait
xcrun stapler staple "$APP"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

spctl --assess --type execute --verbose "$APP"

SHA="$(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
echo "$ZIP"
echo "sha256: $SHA"

if [[ "$PUBLISH" == "--publish" ]]; then
  gh release create "v$VERSION" "$ZIP" --title "Huddle Eye $VERSION" --generate-notes
fi
