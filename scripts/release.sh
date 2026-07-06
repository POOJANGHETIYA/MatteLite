#!/bin/bash
#
# release.sh — Build, Developer ID sign, notarize, staple, and package MatteLite
#              into a distributable DMG for direct (website) distribution.
#
# Prerequisites (one-time, requires a paid Apple Developer account):
#   1. A "Developer ID Application" certificate installed in your login keychain.
#   2. A stored notarization profile named below, created once with:
#        xcrun notarytool store-credentials "MatteLiteNotary" \
#          --apple-id "you@example.com" --team-id "YOURTEAMID" \
#          --password "app-specific-password"
#
# Usage:
#   TEAM_ID=YOURTEAMID ./scripts/release.sh
# or edit the defaults below.
#
set -euo pipefail

# ===================== Configure these =====================
TEAM_ID="${TEAM_ID:-REPLACE_WITH_TEAM_ID}"
# The exact certificate name from `security find-identity -v -p codesigning`.
# Leaving the "(TEAM_ID)" suffix lets codesign disambiguate if you have several.
SIGN_ID="${SIGN_ID:-Developer ID Application}"
NOTARY_PROFILE="${NOTARY_PROFILE:-MatteLiteNotary}"
# ===========================================================

PROJECT="MatteLite.xcodeproj"
SCHEME="MatteLite"
CONFIG="Release"
BUILD_DIR="build/release"
APP_PATH="$BUILD_DIR/Build/Products/$CONFIG/MatteLite.app"
DIST="dist"
DMG="$DIST/MatteLite.dmg"

cd "$(dirname "$0")/.."

if [[ "$TEAM_ID" == "REPLACE_WITH_TEAM_ID" ]]; then
  echo "✗ Set TEAM_ID first (export TEAM_ID=XXXXXXXXXX or edit this script)." >&2
  exit 1
fi

echo "▶ [1/7] Clean build (Developer ID, hardened runtime)…"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration "$CONFIG" \
  -derivedDataPath "$BUILD_DIR" \
  -destination 'platform=macOS' \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$SIGN_ID" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  ENABLE_HARDENED_RUNTIME=YES \
  OTHER_CODE_SIGN_FLAGS="--timestamp --options runtime" \
  clean build

echo "▶ [2/7] Verifying app signature…"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"
codesign -dvv "$APP_PATH" 2>&1 | grep -E "Authority|TeamIdentifier|Runtime" || true

echo "▶ [3/7] Notarizing the app…"
ZIP="$BUILD_DIR/MatteLite.zip"
/usr/bin/ditto -c -k --keepParent "$APP_PATH" "$ZIP"
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait

echo "▶ [4/7] Stapling the app…"
xcrun stapler staple "$APP_PATH"

echo "▶ [5/7] Building DMG…"
rm -rf "$DIST" && mkdir -p "$DIST/stage"
cp -R "$APP_PATH" "$DIST/stage/"
ln -s /Applications "$DIST/stage/Applications"
hdiutil create -volname "MatteLite" -srcfolder "$DIST/stage" \
  -ov -format UDZO "$DMG" >/dev/null
rm -rf "$DIST/stage"
codesign --sign "$SIGN_ID" --timestamp "$DMG"

echo "▶ [6/7] Notarizing the DMG…"
xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait

echo "▶ [7/7] Stapling the DMG…"
xcrun stapler staple "$DMG"

echo
echo "✅ Done. Gatekeeper-ready artifact:"
echo "    $DMG"
echo "Verify on a clean machine with:  spctl -a -t open --context context:primary-signature -v \"$DMG\""
