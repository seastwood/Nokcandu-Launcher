# Launcher split from Nokcandu (December 23, 2026)

## Goal

Make this repository, a full-history copy of Nokcandu 0.16.12-beta.1, into the standalone game launcher
Nokcanlaunch: remove remapping and streaming, give it its own app name and bundle identifier, and keep the helper
side of the [launcher connection](../launcher-connection.md). Nokcandu 0.17 made the opposite cut in its own
repository; nothing in the Nokcandu repository was changed by this work.

## What was done

- `Package.swift`: the products and targets for streaming (`NokcanduStreamCore`, `NokcanduMbedTLS`,
  `NokcanduOpus`, `NokcanduRemotePlay`) were removed. `NokcanduPadEngine` stays: the helper dylib compiles
  `padengine.c` in, and its tests cover the map format Nokcandu publishes.
- Sources: the Controls and Streams tabs, the profile editor, desktop controller, takeover, overlays, routines and
  device drivers were removed. `AppFeature` has one case, `games`; a saved Nokcandu feature list can't hide it.
- `HelperProfiles` (new) replaces the remapper's profile store with the one question the launcher still asks: does
  this Windows environment use a profile, so its controllers go through Wine's SDL driver?
- `PreferencesImport` (new) copies Nokcandu's preferences once on first launch.
- `build-app.sh`, `make-dmg.sh`, the release and Homebrew workflows and the cask template build and publish
  `Nokcanlaunch.app` with bundle identifier `io.github.seastwood.nokcanlaunch` and updates from
  `seastwood/Nokcanlaunch`. `AppRollback` checks that identifier and the `Nokcanlaunch` executable.
- Documents about remapping and streaming were removed, and links to their investigations now point at Nokcandu's
  repository. New: [separation from Nokcandu](../separation-from-nokcandu.md), the helper-side
  [launcher connection](../launcher-connection.md).

## Verification

- `swift build` succeeds with no errors. `./build-app.sh` builds `Nokcanlaunch.app` with bundle identifier
  `io.github.seastwood.nokcanlaunch` and version 0.17.0-beta.1, including `nokcandu-rawmouse.dylib`. Its
  `--ui-check` passes (8 layouts). The executable product was renamed to `Nokcanlaunch` for this; the Swift targets
  keep their names.
- `swift test`: all 574 XCTests pass. Skips are the existing ones that need locally owned game files. The first run
  failed eight `AppRollbackTests` because their test app still used the `Nokcandu` executable name and restore
  command name; the fixtures now use `Nokcanlaunch`, matching the app.
- `python3 -m unittest discover -s Tests/BuildScripts`: 49 tests pass (2 skipped). `test_entitlements.py` uses the
  new bundle identifier.
- Checked that the helper (`Resources/rawmouse/padmap.m`) still reads `controller-profiles-off`,
  `controller-profiles-everywhere`, `controller-players` and `controller-calibrate`, and writes `pad-active`,
  `pad-players-seen` and `pad-feed`, with the paths in the launcher connection document.

## Not yet verified

- The app hasn't been opened side by side with Nokcandu 0.17 on a Mac with existing games, so the shared library
  view and the one-time preferences copy are covered by unit tests only.
- No signed release has been built from this repository; the release workflow's secrets must be set in the new
  GitHub repository first.
