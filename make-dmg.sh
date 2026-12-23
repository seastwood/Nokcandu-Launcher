#!/bin/bash
# Builds Nokcanlaunch.app (release) and packages it as build/Nokcanlaunch-<version>.dmg (+ .sha256).
#   ./make-dmg.sh            build, test and package
#   SKIP_TESTS=1 ./make-dmg.sh
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(tr -d '[:space:]' < VERSION)"
if [ "${SKIP_TESTS:-0}" = 1 ]; then ./build-app.sh; else ./build-app.sh --test; fi
STAGE="$(mktemp -d)/Nokcanlaunch"
mkdir -p "$STAGE"
ditto build/Nokcanlaunch.app "$STAGE/Nokcanlaunch.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/First open — read me.txt" <<'TXT'
Installing Nokcanlaunch
1. Drag Nokcanlaunch into Applications.
2. Open Nokcanlaunch from Applications.

Nokcanlaunch isn't signed with a paid Apple Developer certificate yet, so the first time macOS says it
"can't verify" Nokcanlaunch. To open it anyway:
  • Click Done (not Move to Trash).
  • Open System Settings → Privacy & Security, scroll down, and click "Open Anyway" next to Nokcanlaunch.
  • Confirm with your password or Touch ID.
You only need to do this once. Nokcanlaunch updates itself after that.

Requirements: a Mac with Apple silicon (M1 or later), macOS 14 or newer.
Windows games need Rosetta 2 and a downloaded Wine engine; the welcome screen sets them up.
For controller profiles in your games, use Nokcanlaunch alongside Nokcanlaunch.

Source code, help and updates: https://github.com/seastwood/Nokcanlaunch
TXT
DMG="build/Nokcanlaunch-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -volname "Nokcanlaunch $VERSION" -srcfolder "$STAGE" -ov -format UDZO -fs APFS "$DMG" >/dev/null
rm -rf "$(dirname "$STAGE")"
# Notarize when Apple credentials are available (Developer ID builds); otherwise the DMG is left as is.
if [ -n "${NOTARY_APPLE_ID:-}" ] && [ -n "${NOTARY_TEAM_ID:-}" ] && [ -n "${NOTARY_PASSWORD:-}" ] && [ -n "${NOKCANDU_SIGN_IDENTITY:-}" ]; then
  codesign --force --timestamp --sign "$NOKCANDU_SIGN_IDENTITY" "$DMG"
  xcrun notarytool submit "$DMG" --apple-id "$NOTARY_APPLE_ID" --team-id "$NOTARY_TEAM_ID" --password "$NOTARY_PASSWORD" --wait
  xcrun stapler staple "$DMG"
fi
# File name only, so `shasum -c` works beside the download.
(cd "$(dirname "$DMG")" && shasum -a 256 "$(basename "$DMG")") | tee "$DMG.sha256"
echo "Packaged $(pwd)/$DMG"
