# Launcher connection

Nokcandu-Launcher installs, launches and maintains games. Controller remapping is done by
[Nokcandu](https://github.com/seastwood/Nokcandu), a separate app. This document describes the small, optional
protocol through which Nokcandu's controller profiles reach the games Nokcandu-Launcher runs.

The protocol is the one game apps made by Nokcandu 0.16 and earlier already speak, unchanged. Nokcandu-Launcher keeps
the **helper side**: the helper library `nokcandu-rawmouse.dylib` built into every game app from `Resources/rawmouse`
(the profile code is in `Resources/rawmouse/padmap.m`, with the pad engine `Sources/NokcanduPadEngine/padengine.c`
compiled in). Nokcandu keeps the reading side. Nokcandu-Launcher's app itself only reads whether an environment uses a
profile (`Sources/NokcanduCore/HelperProfiles.swift`), so it can route controllers through Wine's SDL driver.

## Scope and guarantees

- Everything here is optional. Without Nokcandu on the Mac, the helper finds none of the files below and the game's
  controllers reach Windows as Wine presents them. A game app's own `SharedSupport/nokcandu/pad-map`, made by
  Nokcandu 0.16 and earlier, still applies.
- Nokcandu only reads a game's files and sends datagrams to sockets the helper created. It never writes into a game
  app, its Windows environment or its saves.
- Nokcandu-Launcher owns everything inside the game: its Wine engine, its controller driver and its settings.
- The names `~/Library/Application Support/Nokcandu/`, `Contents/SharedSupport/nokcandu/` and
  `nokcandu-rawmouse.dylib` stay as they are although the app is now called Nokcandu-Launcher: Nokcandu recognises a
  launcher game by that dylib, and installed game apps are never rebuilt.

## Recognising a launcher game

When an app comes to the front, Nokcandu checks whether the app (or, for a program inside a game app, the enclosing
`…/<Game>.app/Contents/SharedSupport/GameApp/<Program>.app` wrapper) contains
`Contents/SharedSupport/nokcandu/nokcandu-rawmouse.dylib`.

## What Nokcandu publishes

In `~/Library/Application Support/Nokcandu/`, for every helper to read:

| File | Meaning |
| --- | --- |
| `controller-profiles-off` | Present while all controller profiles are off |
| `controller-profiles-everywhere` | The id of the profile set to apply everywhere, if any |
| `controller-profiles-everywhere.map` | That profile compiled to the pad engine's text format |
| `controller-calibrate` | Touched to ask for a gyro calibration |
| `controller-players` | Which player each connected controller is (`nokplayers 1`, then one `c …` line per controller; see `ControllerRoster.playersText`) |

Nokcandu also listens on `controller-rumble.sock` (Unix datagram) in the same folder for rumble a game asks for on
a controller only Nokcandu can rumble (`nokcandu-rumble 1 <vendor hex> <product hex> <low> <high> <ms> <name>`,
`ControllerRumble.Request.parse`).

## What the helper offers

In the game app's `Contents/SharedSupport/nokcandu/` folder:

| File | Meaning |
| --- | --- |
| `pad-active` | The process id of a game process running a profile of its own. While it matches the game in front, Nokcandu leaves the controller to the game and its menu shows "*Game*: its launcher's profile" |
| `pad-players-seen` | `pid <n>`, then `<controller key> <player>` lines: the player each controller became in the game. Ignored once that process has exited |
| `pad-feed` | The path of a datagram socket for a controller Nokcandu reads itself (the original Steam Controller). Messages are 4 bytes: kind (1 button, 2 axis), code, and a signed 16-bit value |

In Nokcandu's private socket folder `/tmp/nokcandu-<uid>/` (a real directory owned by the user with mode 0700;
Nokcandu refuses any other):

| Socket | Meaning |
| --- | --- |
| `nokcandu-pad-<uid>-<pid>.sock` | Keys, mouse buttons and relative mouse movement for the game process `<pid>` while it is in front. Messages are 12 bytes: kind, down, a 16-bit code, and 32-bit dx and dy |
| `nokcandu-pad-<uid>-<pid>.sock.buttons` | Present when the helper accepts mouse buttons through the socket |

Nokcandu removes leftover sockets whose process has exited (`PadSocketLeftovers`). For games started before
November 14, 2026, it also looks in `/tmp` itself.

## Changing the protocol

The two sides now ship separately, so a change must keep working with the other side's older versions:

- Add new files or message kinds rather than changing the meaning of existing ones, and ignore unknown ones.
- Keep the file names and formats above stable. Game apps made by Nokcandu 0.16 and earlier are never rebuilt.
- Record any change here and in Nokcandu's copy of this document (`docs/launcher-connection.md`) in the same release.
