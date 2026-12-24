<p align="center">
  <img src="Resources/AppIcon.png" width="140" alt="Nokcanlaunch icon">
</p>

<h1 align="center">Nokcanlaunch</h1>

<p align="center">
  <strong>A Windows and Mac game launcher for Apple silicon Macs, built on Wine.</strong>
</p>

<!-- While only beta releases exist, the download links and badge point at all releases. Once the first full release is out, point them back at /releases/latest and drop include_prereleases. -->
<p align="center">
  <a href="https://github.com/seastwood/Nokcanlaunch/releases"><img alt="Latest release" src="https://img.shields.io/github/v/release/seastwood/Nokcanlaunch?include_prereleases&label=download&color=e0a46b"></a>
  <a href="https://discord.gg/FDZMVgPD2S"><img alt="Discord" src="https://img.shields.io/badge/discord-join-5865F2?logo=discord&logoColor=white"></a>
  <img alt="Apple silicon, macOS 14 or newer" src="https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20silicon-555">
  <a href="LICENSE"><img alt="GPL v3" src="https://img.shields.io/badge/license-GPL%20v3-555"></a>
</p>

<p align="center">
  <a href="https://github.com/seastwood/Nokcanlaunch/releases"><strong>Download the latest release</strong></a> · <a href="https://discord.gg/FDZMVgPD2S">Discord</a> · <a href="docs/index.md">Docs</a>
</p>

<p align="center">
  <a href="docs/gallery/windows-game.png"><img width="70%" src="docs/gallery/windows-game.png" alt="The Games tab: the library and a game's Display settings (graphics, resizable window, resolution)"></a>
</p>

## Features

- **Windows games as Mac apps (experimental),** built on Wine: install from a disc, installer, folder, Steam, GOG, Epic, Amazon or Battle.net, and open each game from Finder, the Dock or Launchpad.
- **One-click fixes** for known problems, each with Undo, and restore points before changes.
- **Wine engines** chosen per game, with a resizable game window, graphics and display settings.
- **Storage:** keep games on an external drive, move them, and see what uses space.
- **Mac games** in the same library.

Nokcanlaunch used to be the Games part of [Nokcandu](https://github.com/seastwood/Nokcandu). Controller remapping and streaming stay in Nokcandu; with both installed, Nokcandu's controller profiles apply in Nokcanlaunch's games (see [launcher connection](docs/launcher-connection.md) and [separation from Nokcandu](docs/separation-from-nokcandu.md)).

## Install

1. Download `Nokcanlaunch-<version>.dmg` from [Releases](https://github.com/seastwood/Nokcanlaunch/releases) and drag **Nokcanlaunch** into **Applications**, or, from the first full (non-beta) release on, install it with [Homebrew](https://brew.sh):

   ```bash
   brew install --cask seastwood/tap/nokcanlaunch
   ```

2. The first time, macOS says it can't verify the app: click **Done**, then **System Settings → Privacy & Security → Open Anyway**. After that, Nokcanlaunch updates itself to each full release. Betas are listed on the Releases page and installed by hand, and each downloaded beta may need **Open Anyway** again. With Homebrew, `brew uninstall --cask nokcanlaunch` removes it.
3. For Windows games, the setup checklist installs Rosetta 2 and a tested Wine engine. Games you set up with Nokcandu 0.16 are already in the library.

## Good to know

- Use only games you own. Nokcanlaunch doesn't include or download games.
- Games with kernel-level anti-cheat generally can't run under Wine.
- Apple has announced full Rosetta ends with macOS 28. Wine engines are Intel code today.
- Problems? [Open an issue](https://github.com/seastwood/Nokcanlaunch/issues). For a game, save its **Diagnostics** report first.
- Security problems: please report them privately, as described in [SECURITY.md](SECURITY.md).

## Build from source

```
./build-app.sh --test --install   # test, build, install to ~/Applications/Nokcanlaunch.app
./make-dmg.sh                     # release DMG in build/
```

Needs Xcode or the Command Line Tools (Swift 5.9+). To release, bump `VERSION`, add `release-notes/v<version>.md` and push a `v<version>` tag. More in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) and the [documentation index](docs/index.md).

## Credits & licenses

Nokcanlaunch is licensed under the GNU General Public License, version 3 (see [LICENSE](LICENSE)). Releases up to and including 0.12.18 were published under the MIT license, and those copies keep it.

- Downloaded at runtime from their official releases: Wine and the Sikarugir engine/wrapper (LGPL-2.1+, [Sikarugir-App](https://github.com/Sikarugir-App)), which bundle DXVK (zlib), Mesa KosmicKrisp (MIT), MoltenVK (Apache-2.0) and Apple's D3DMetal (Apple's license), and LAV Filters (GPL-2.0, on request).
- When you use them: the store clients [gogdl](https://github.com/Heroic-Games-Launcher/heroic-gogdl), [legendary](https://github.com/derrod/legendary) and [nile](https://github.com/imLinguin/nile) (GPL-3.0, run as separate programs), [winetricks](https://github.com/Winetricks/winetricks) (LGPL-2.1+), fix data from [umu-protonfixes](https://github.com/Open-Wine-Components/umu-protonfixes) (BSD-2-Clause) and anti-cheat data from [AreWeAntiCheatYet](https://github.com/AreWeAntiCheatYet/AreWeAntiCheatYet) (MIT).
- Nokcanlaunch's Wine Mac driver (for the resizable window) is built from Wine's source with the patches in [Engine/winemac](Engine/winemac) (LGPL-2.1+).

**Settings → Credits** in the app lists every open-source project Nokcanlaunch uses, with links to support them. Nokcanlaunch isn't affiliated with Apple, Microsoft, Sony, Valve, Blizzard, GOG, Epic Games, Amazon, EA, Ubisoft or the Wine project.
