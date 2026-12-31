# Rename to Nokcandu-Launcher

Nokcanlaunch, the app Windows games moved to in Nokcandu 0.17, is called **Nokcandu-Launcher** from 0.17.2 on. Only the name
users see changed. Everything existing installations, Nokcandu and earlier versions depend on kept the old name.

## What changed

| Item | Before | After |
| --- | --- | --- |
| Name in the app, menus, windows, Info.plist (`CFBundleName`, `CFBundleDisplayName`) and docs | Nokcanlaunch | Nokcandu-Launcher |
| GitHub repository (update checks, issue and release links) | `seastwood/Nokcanlaunch` | `seastwood/Nokcandu-Launcher`. GitHub redirects the old web and API addresses |
| Release disk image | `Nokcanlaunch-<version>.dmg` showing `Nokcanlaunch.app` | `Nokcandu-Launcher-<version>.dmg` showing `Nokcandu-Launcher.app` |
| Homebrew cask | `nokcanlaunch` (rendered, never published to the tap) | `nokcandu-launcher`; `cask_renames.json` in seastwood/homebrew-tap (added by hand, not by the workflow) maps the old name |
| Recovery script in each saved version | `Restore Nokcanlaunch.command` | `Restore Nokcandu-Launcher.command` (old copies keep theirs and are still reused) |

## What did not change, and why

- **Bundle identifier `io.github.seastwood.nokcanlaunch`.** Preferences, saved window state, Homebrew `zap` paths, Nokcandu's
  companion detection (`CompanionLauncher.bundleIdentifier`) and the updater's signer and identity checks are tied to it.
- **Executable `Contents/MacOS/Nokcanlaunch` and the SwiftPM product `Nokcanlaunch`.** `AppRollback.info` in 0.17.1 and earlier
  accepts only that executable. Keeping it lets old copies update to new releases and new copies go back to old ones.
  macOS crash reports keep the `Nokcanlaunch-…` prefix for the same reason.
- **URL scheme `nokcanlaunch://`, launchd labels (`…nokcanlaunch.devwatch`, `nokcanlaunch.installwait`), the data folder
  `~/Library/Application Support/Nokcandu`, the launcher-connection files and labels.** Renaming them would break links,
  installed agents and the connection to Nokcandu for no visible gain.
- **The development build `build/Nokcanlaunch.app` and its install path `~/Applications/Nokcanlaunch.app`.** Development scripts,
  the socket-event CI and bundled-resource lookups use these paths; only `make-dmg.sh` gives the release its new file name.

## Updating existing installations

The updater of 0.17.1 and earlier opens only `Nokcanlaunch.app` inside a release's disk image. `make-dmg.sh` therefore adds a
hidden `Nokcanlaunch.app` beside the visible `Nokcandu-Launcher.app`: an APFS clone made inside a writable image, which
`hdiutil convert` keeps shared, so the disk image stays the same size (verified: 13.4 MB with both, 13.5 MB with one copy).
The new updater opens `Nokcandu-Launcher.app` first and falls back to `Nokcanlaunch.app` for older releases
(`AppUpdate.dmgAppNames`).

An update replaces the app in place, so an existing copy keeps its file name (`Nokcanlaunch.app`) and shows the new name in its
menu bar and windows. Renaming the file in Finder is safe: updates and recovery use the running app's path. Nothing renames it
automatically, because a moved app would break Dock items, login items and scripts that point at the old path.

Dragging `Nokcandu-Launcher.app` from a new disk image next to an existing `Nokcanlaunch.app` leaves two copies with the same
bundle identifier, so login items and `nokcanlaunch://` links may open either. The 0.17.2 release notes ask people to update in
the app or delete the old copy first.

Files written into games (perf.env, launcher scripts and the shared Steam helper) keep their pre-rename
wording (`Nokcanlaunch`), because `CustomGames.upgradeLaunchers` and `Performance.refreshEnvFiles` rewrite
any file whose text differs from the template. Renaming them would rewrite every game's launcher and make a running shared
Steam ask for a restart. The engine-share folder `.Nokcanlaunch Shared Engine Files` on game drives also keeps its name.

**Migration:** none needed; no data moves. **Undo:** a release built before the rename can be installed from Settings → Updates.
It is the same bundle identifier and executable, so it opens the same data.

## Not verified yet

- An update from an installed 0.17.1 to the first renamed release. The disk image layout and the hidden copy's signature were
  checked locally; the full swap runs on the first release.
- The Homebrew workflow builds the cask from `Nokcandu-Launcher-<version>.dmg`, so it only works for releases made after the
  rename. The tap still has no cask until the `HOMEBREW_TAP_TOKEN` secret is added.
