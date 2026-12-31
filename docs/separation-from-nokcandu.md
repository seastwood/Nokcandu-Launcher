# Separation from Nokcandu

December 23, 2026. Nokcanlaunch began as the Games part of Nokcandu. From 0.17 the two are separate apps from one
shared history: Nokcandu remaps controllers and streams games, and Nokcanlaunch installs, launches and maintains
games. This document records what moved, what was kept on purpose, and how existing installations carry over.

## What changed

| | Nokcandu 0.17 | Nokcanlaunch 0.17 |
| --- | --- | --- |
| App | `Nokcandu.app` | `Nokcanlaunch.app` (renamed Nokcandu-Launcher in 0.17.2; see [rename](rename-to-nokcandu-launcher.md)) |
| Bundle identifier | `io.github.seastwood.nokcandu` | `io.github.seastwood.nokcanlaunch` |
| Repository and updates | `seastwood/Nokcandu` releases | `seastwood/Nokcanlaunch` releases |
| Contents | Controls, profile editor, overlays, routines, streams | Games, Wine engines, stores, fixes, storage, helper |

Removed from Nokcanlaunch: the Controls tab and profile editor, the desktop controller and controller takeover,
overlays, routines, the streaming clients (Moonlight/Sunshine and PlayStation Remote Play) with their vendored
libraries (`NokcanduStreamCore`, `NokcanduMbedTLS`, `NokcanduOpus`, `NokcanduRemotePlay`), and their tests and
documents. Remapping and streaming lessons stay in Nokcandu's `docs/engineering-learnings.md`; links from this
repository to those investigations point at Nokcandu's copies.

## Kept on purpose

These names still say "nokcandu" because installed game apps and earlier versions depend on them:

- The data folder `~/Library/Application Support/Nokcandu` (library records, engines, fixes, restore points,
  backups, diagnostics). Changing it would orphan every installed game.
- Inside game apps: `Contents/SharedSupport/nokcandu/`, `nokcandu-rawmouse.dylib` and the `NokcanduRecipe` and
  `NokcanduLauncherScript` Info.plist keys. Nokcandu recognises a launcher game by that dylib.
- The "Nokcandu Games" folder name on drives, `.Nokcandu Restore Points`, and the launchd labels
  `io.github.seastwood.nokcandu.gamesvolumes` and `io.github.seastwood.nokcandu.network`, so agents installed by
  0.16 are recognised rather than duplicated.
- The Swift module and target names (`NokcanduCore`, `NokcanduPadEngine`, …). They are internal and renaming them
  would only make the shared history harder to compare.
- The helper side of the [launcher connection](launcher-connection.md), unchanged.

## Fresh installation and migration

- **Fresh installation:** Nokcanlaunch opens on the Games welcome and its setup checklist (Rosetta 2 and a Wine
  engine). Nokcandu isn't needed.
- **Existing Nokcandu 0.16 installation:** the library appears as it was because the data folder is shared. On first
  launch `PreferencesImport` copies Nokcandu's preferences that Nokcanlaunch hasn't set, skipping Nokcandu's tabs,
  feature list, update state and What's New state. It marks the welcome as done only if Games was among the
  sections Nokcandu showed. It runs once (`preferencesImportedFromNokcandu.v1`) and never writes Nokcandu's domain.
  Tests: `Tests/NokcanduCoreTests/PreferencesImportTests.swift`.
- **Nothing on disk is moved or rewritten** by installing or opening Nokcanlaunch.

## Limits

- Nokcandu 0.16 (which still has Games) and Nokcanlaunch both manage the same data folder. Run one of them for games,
  not both at once; Nokcandu 0.17 no longer touches games.
- Older release notes in `release-notes/` describe Nokcandu, including its remapping and streaming features. They are
  kept as history.

## Undo

Quit and delete `Nokcanlaunch.app`, and optionally
`defaults delete io.github.seastwood.nokcanlaunch`. The data folder and game apps are unchanged, so Nokcandu 0.16.11
opens the same games again.
