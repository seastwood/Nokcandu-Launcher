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
- ~~No signed release has been built from this repository.~~ Superseded: the release workflow's signing secrets
  are set, and 0.17.0 beta 1, 0.17.0 beta 2 and 0.17.1 were built and published from this repository.

## 0.17.1 release (December 24, 2026)

- The first `v0.17.1` tag pointed at d0b58a1 and its release was published from that commit. The fix for Nokcandu
  GitHub issue 25 (closing the window no longer quits; the Dock icon reopens it) landed afterwards in 1e28402 and
  was added to `release-notes/v0.17.1.md`, so the published DMG did not contain a change its notes described.
  Before deletion, `gh release view v0.17.1` showed one download per asset, and the Homebrew cask job had been
  cancelled before it got a runner, so the cask was not updated. The release was deleted and `v0.17.1` was moved to 1e28402
  and rebuilt, rather than publishing a 0.17.2 whose version would no longer match Nokcandu 0.17.1.
- Affected: anyone who installed the first 0.17.1 DMG has a build without the issue 25 fix, and the updater does not
  offer the rebuilt 0.17.1 because the version is the same (only the build number differs). Reinstalling 0.17.1 from
  the releases page, or taking the next release, fixes it.
- Nokcandu 0.17.1 was published before the rebuilt Nokcanlaunch 0.17.1, so for a short time its notes linked to a
  missing Nokcanlaunch release. Publish Nokcanlaunch first when the two are released together.
- Undo: revert 1e28402 and release the next version; the data folder is unchanged by either build.
- The rebuilt 0.17.1 was published from 1e28402 (build 493). Verified on a test Mac: the DMG matches its `.sha256`,
  the bundle id is `io.github.seastwood.nokcanlaunch`, the version is 0.17.1, `codesign --verify --deep --strict`
  passes, and the binary contains the issue 25 reopen handler. Gatekeeper rejects it as expected for the self-signed
  build (the DMG includes the first-open read-me).
- Unresolved: the Homebrew job after the rebuild failed at `brew style` (`Cask/Desc`, the description named the
  platform). The template is fixed, but the cask is not in the tap until that change is on `main`, `HOMEBREW_TAP_TOKEN` is set and the
  workflow is run with publishing ticked; see `docs/engineering-learnings.md`.
