#!/bin/bash
# Builds the app (release; build/Nokcanlaunch.app) and packages it as build/Nokcandu-Launcher-<version>.dmg (+ .sha256).
# The disk image shows Nokcandu-Launcher.app. It also holds a hidden Nokcanlaunch.app, an APFS clone of the same files
# (no extra space), because the updater of 0.17.1 and earlier opens only that name.
#   ./make-dmg.sh            build, test and package
#   SKIP_TESTS=1 ./make-dmg.sh
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(tr -d '[:space:]' < VERSION)"
if [ "${SKIP_TESTS:-0}" = 1 ]; then ./build-app.sh; else ./build-app.sh --test; fi
WORK="$(mktemp -d)"
STAGE="$WORK/Nokcandu-Launcher" RW="$WORK/rw.dmg" MNT="$WORK/mnt"
cleanup() { [ -d "$MNT" ] && hdiutil detach "$MNT" -force >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
mkdir -p "$STAGE"
ditto build/Nokcanlaunch.app "$STAGE/Nokcandu-Launcher.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/First open — read me.txt" <<'TXT'
Installing Nokcandu-Launcher
1. Drag Nokcandu-Launcher into Applications.
2. Open Nokcandu-Launcher from Applications.

Nokcandu-Launcher isn't signed with a paid Apple Developer certificate yet, so the first time macOS says it
"can't verify" Nokcandu-Launcher. To open it anyway:
  • Click Done (not Move to Trash).
  • Open System Settings → Privacy & Security, scroll down, and click "Open Anyway" next to Nokcandu-Launcher.
  • Confirm with your password or Touch ID.
You only need to do this once. Nokcandu-Launcher updates itself after that.

Requirements: a Mac with Apple silicon (M1 or later), macOS 14 or newer.
Windows games need Rosetta 2 and a downloaded Wine engine; the welcome screen sets them up.
For controller profiles in your games, use Nokcandu-Launcher alongside Nokcandu.

Source code, help and updates: https://github.com/seastwood/Nokcandu-Launcher
TXT
DMG="build/Nokcandu-Launcher-$VERSION.dmg"
rm -f "$DMG"
# Writable image first, so the hidden copy can be a clone inside it; converting keeps clones shared.
SIZE_MB=$(( $(du -sm "$STAGE" | cut -f1) * 2 + 64 ))
hdiutil create -volname "Nokcandu-Launcher $VERSION" -size "${SIZE_MB}m" -fs APFS -type UDIF -ov "$RW" >/dev/null
mkdir -p "$MNT"
hdiutil attach "$RW" -nobrowse -noautoopen -mountpoint "$MNT" >/dev/null
ditto "$STAGE" "$MNT"
cp -Rc "$MNT/Nokcandu-Launcher.app" "$MNT/Nokcanlaunch.app"
chflags -h hidden "$MNT/Nokcanlaunch.app"
codesign --verify --deep --strict "$MNT/Nokcanlaunch.app"
# Spotlight or fseventsd can hold a freshly written volume for a moment.
for try in 1 2 3 4 5; do hdiutil detach "$MNT" >/dev/null 2>&1 && break; [ "$try" = 5 ] && hdiutil detach "$MNT" -force >/dev/null; sleep 2; done
rmdir "$MNT"
hdiutil convert "$RW" -format UDZO -ov -o "$DMG" >/dev/null
rm -rf "$WORK"
# Notarize when Apple credentials are available (Developer ID builds); otherwise the DMG is left as is.
if [ -n "${NOTARY_APPLE_ID:-}" ] && [ -n "${NOTARY_TEAM_ID:-}" ] && [ -n "${NOTARY_PASSWORD:-}" ] && [ -n "${NOKCANDU_SIGN_IDENTITY:-}" ]; then
  codesign --force --timestamp --sign "$NOKCANDU_SIGN_IDENTITY" "$DMG"
  xcrun notarytool submit "$DMG" --apple-id "$NOTARY_APPLE_ID" --team-id "$NOTARY_TEAM_ID" --password "$NOTARY_PASSWORD" --wait
  xcrun stapler staple "$DMG"
fi
# File name only, so `shasum -c` works beside the download.
(cd "$(dirname "$DMG")" && shasum -a 256 "$(basename "$DMG")") | tee "$DMG.sha256"
echo "Packaged $(pwd)/$DMG"
