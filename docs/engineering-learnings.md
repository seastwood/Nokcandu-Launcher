# Engineering learnings

Nokcanlaunch split from Nokcandu in December 2026. Lessons about controller remapping, the controller
picture and editor, and game streaming stayed with Nokcandu and were removed here; see Nokcandu's own
`docs/engineering-learnings.md`. What remains covers games, Wine engines, stores, storage, the helper inside
each game app and the app's own update and recovery.

## Nokcanlaunch is a separate app from Nokcandu (December 23, 2026)

- **Scope:** the whole app. Remapping (Controls tab, profile editor, desktop controller, overlays, routines) and
  streaming (Moonlight/Sunshine and PlayStation clients, with their Mbed TLS, Opus and chiaki libraries) are gone.
  The app is named Nokcanlaunch, with bundle identifier `io.github.seastwood.nokcanlaunch`, so it installs next to
  Nokcandu (`io.github.seastwood.nokcandu`) instead of replacing it.
- **Kept on purpose:** the data folder `~/Library/Application Support/Nokcandu`, the `SharedSupport/nokcandu`
  folder inside game apps, the `NokcanduRecipe` and `NokcanduLauncherScript` keys, the "Nokcandu Games" folder
  name and the helper's file and socket names. Game apps made by Nokcandu 0.16 and earlier read these and are never
  rebuilt, so renaming any of them would break installed games.
- **Helper side kept:** the helper (`Resources/rawmouse`, with the pad engine compiled in) still reads the files
  Nokcandu publishes and offers `pad-active`, `pad-players-seen`, `pad-feed` and the input sockets, exactly as in
  [launcher connection](launcher-connection.md). `HelperProfiles` only reads whether an environment uses a profile.
- **Migration:** on first launch `PreferencesImport` copies Nokcandu's preferences that Nokcanlaunch hasn't set
  (sort order, categories, favourites, default engine) and skips Nokcandu's tabs, update state and welcome flag,
  unless Games was among the sections shown. It never writes Nokcandu's own domain and runs once.
- **Evidence:** `swift build`, the full XCTest suite and the build-script tests pass. Details are in the
  [launcher split investigation](investigations/launcher-split-2026-12-23.md).

## Confirmed shared lessons

| Lesson | Retained behavior | Evidence and implementation |
| --- | --- | --- |
| A session's background programs can outlive its Wine server. | The shared Steam's script ends them (`nokcandu-settings --end-leftovers`, `WineTools.endLeftovers`) after Steam closes and before it starts; never while a server of that environment runs, and never a program younger than 15 s. | November 16, 2026: three sets of services.exe, winedevice.exe and steamwebhelper.exe in the shared Steam (one from November 13), one wineserver. Each winedevice had Nokcandu's helper and the controllers open and followed the same controller profile. Seen alongside a Switch Pro gyro that stopped in Trackmania; not shown to be its cause. Why they survive is not established (suspected: the helper's own threads keep a process alive after Wine ends its threads). |
| Extra DLL fixes must not replace graphics-backend rules. | Merge renderer defaults with component/user rules by DLL name; explicit per-DLL choices win. Apply to standalone and hosted launchers. | Tests execute generated shell exports for all six graphics modes and hosted games. [CustomGame.swift](../Sources/NokcanduCore/CustomGame.swift), [HostedSettings.swift](../Sources/NokcanduCore/HostedSettings.swift), [tests](../Tests/NokcanduCoreTests/RendererOverrideTests.swift). |
| Installation and the application started by setup have different lifetimes. | General EXE/MSI setup hands control back without waiting for a launcher to quit. Continue checks installed programs; program selection and self-check remain separate validation steps. | Reproduced by Ubisoft setup leaving its client open. Tests reject empty installations and verify no indefinite `/wait` handoff. [CustomInstall.swift](../Sources/NokcanduCore/CustomInstall.swift), [tests](../Tests/NokcanduCoreTests/InstallerHandoffTests.swift). |
| Descendants can retain installer output pipes after the original process exits. | Bound output, drain nonblocking, honor cancellation/timeouts, and stop waiting for EOF held by descendants. | EA/DLC setup exposed the hang. [Support.swift](../Sources/NokcanduCore/Support.swift). |
| Native ARM utilities must not load an Intel Wine helper. | Scope injection to Wine invocations; preserve child-process routing without exporting the helper globally to Python/shell utilities. | Zero Hour's native Python failed with an incompatible-architecture error; visible game startup recovered after the shared fix. [HelperPatch.swift](../Sources/NokcanduCore/HelperPatch.swift). |
| Browser workers and background services are not foreground games. | Exclude known service/browser/elevation workers from native game-window and input/display hooks. Keep the actual launcher and game eligible. | EA, Steam and Ubisoft worker roles have shared classification and regression coverage. [process roles](../Resources/rawmouse/windows-process-role.h), [tests](../Tests/NokcanduCoreTests/WindowsProcessRoleTests.swift). |
| A stopped Wine server does not necessarily mean every native child exited. | Check the selected environment's owned processes, wait for shutdown and supervisors, then apply settings/reopen. Explain the scope and unsaved-progress risk. Avoid global Wine kills. | An EA game survived its server. Fixture tests verify an owned orphan is stopped and unrelated processes survive. [WineTools.swift](../Sources/NokcanduCore/WineTools.swift). |
| Shared launchers need per-program settings and explicit routing. | Keep supported graphics, arguments, performance and mouse state in each game shortcut; resolve its host for Windows tools. A missing per-game raw-mouse flag means off. | Verified helper loading and per-program matching; settings/profile coverage. [HostedSettings.swift](../Sources/NokcanduCore/HostedSettings.swift), [RawMouse.swift](../Sources/NokcanduCore/RawMouse.swift). |
| The game's registered installation root can be much larger than its executable directory. | Count the registered root; distinguish app/runtime, external content, settings and shared space. Missing files and disconnected drives are different states. | DAO was counted as about 198 MB (`bin_ship`) instead of its full roughly 63 GB installation. [LauncherInstallation.swift](../Sources/NokcanduCore/LauncherInstallation.swift). |
| Removing a shortcut is different from removing an installation. | Offer app-only versus app-and-verified-game-files removal, show paths/drives, preserve shared roots and offline drives, use Trash, and filter genuinely stale launcher entries. | Shared removal fixtures cover path replacement, overlapping roots, offline drives and Trash failures. [GameRemoval.swift](../Sources/NokcanduCore/GameRemoval.swift), [tests](../Tests/NokcanduCoreTests/LauncherRemovalTests.swift). |
| Rollback data belongs to a specific engine. | Keep the original audio driver with its engine's rollback record; never apply another engine's saved driver as a buffer adjustment. | Tests cover present/missing baselines and exclude hosted shortcuts as engine owners. [Updates.swift](../Sources/NokcanduCore/Updates.swift). |
| Game-owned configuration evolves during normal use. | Manage allowlisted settings individually where supported, retain unrelated edits and preserve backups. Fingerprint generated launchers before migration; do not overwrite manual edits. | BF1942 resolution/mod troubleshooting and shared journal/profile tests. [ChangeJournal.swift](../Sources/NokcanduCore/ChangeJournal.swift). |

## Shared media loading and settings restart — October 29, 2026

Chrono Trigger's logo-then-black-screen failure was resolved in a controlled launch by including the bundled GStreamer library directory in Wine's library search path. Media Foundation had failed to create its parser before decoder selection, despite LAV already being installed. `WineEnvironment` now provides this directory centrally for fresh launchers, shared hosts, installers and tools. Recognized generated scripts migrate safely; Steam detects that its old running environment needs restarting. This is not evidence that the unresolved EA gameplay audio issue is fixed.

Apply and Restart now relaunches the selected game's standard launcher after a successful edit, so it starts both its host and the game. An edit failure recovers only the host. The full suite passed 182 tests with six optional skips; the signed build passed. The installed normal restart API check also passed; visual inspection of that relaunch stalled. See the [dated evidence and limits](investigations/chrono-trigger-media-2026-10-29.md).

### Follow-up: choose graphics from the engine, not just the main executable

Chrono Trigger's normal launch needed Compatibility as well as the media path fix. Its default Older 3D games mode failed to create the movie presentation surface; the direct diagnostic had not selected that renderer. The tester confirmed the corrected normal Steam launch works. The OpenGL import resides in `libcocos2d.dll`, which the main executable imports. Shared detection now follows bounded, same-directory imported engine dependencies; install defaults and Recommended Settings use that evidence, while preserving saved choices and confirmed working modes. Unrelated DLLs, outside-directory symlinks and wrong-architecture dependencies cannot choose the mode. See the [follow-up evidence](investigations/chrono-trigger-media-2026-10-29.md#follow-up-normal-launch-black-screen-and-engine-detection).

## Wine 11 launcher surfaces — October 30, 2026

Foreign top-level swapchain support does not imply foreign child-window support. Modern browser
workers need both the Metal-surface API and a correctly positioned remote layer in the window-owning
process. The new Wine 11 driver supplies that path and frame-presentation notifications. A separate
process targeting a child HWND failed before the port and presented successfully after it.

A working launcher also depends on its browser renderer. Steam's software path stayed black; its
GPU browser rendered with DXMT isolated to browser workers while games retained Older 3D graphics.
Export cross-process capability before Windows process creation; changing Unix getenv in a native
constructor cannot retroactively change the inherited Windows environment block. Wine 10 retains
its prior defaults. Steam also persists its own GPU preference; launch flags alone do not override
an older saved off value. Synchronize that preference to Nokcandu's effective choice before startup.
The tester confirmed the installed app renders after this alignment. Remote hosted layers also need
explicit participation in virtual-screen relayout: they are not NSView children. Fixed remote pixel
bounds plus transformed host targets corrected the stale resize/fullscreen picture; the user
confirmed both behaviors in installed Steam and EA. An already-running EA process needed its driver
refresh and restart before receiving the correction. Explicit GPU/software choices
are saved, and effective browser policy enters the restart identity. See the [dated trial record, provenance, migration and limits](investigations/wine11-launcher-surfaces-2026-10-30.md).

## Launcher-specific findings

### Ubisoft Connect — sign-in rendering verified

On the tested Wine 10/DXMT setup, Ubisoft's browser rendered its sign-in form when GPU work stayed in the main browser process. Ubisoft disables CEF launch switches internally, so simply adding `--in-process-gpu` was insufficient.

The `ubisoft-browser` component makes an exact-hash-checked compatibility edit to the tested 32-bit browser library, adds that switch, and enables DXMT cross-process support. The selected renderer's rules are preserved. The original file is backed up and Undo is supported; no browser sandbox or certificate checks are disabled. It is visible only for Ubisoft, can be saved/shared in profiles, and is applied by fresh dedicated Ubisoft setup with the shader compiler and DXMT selection.

The working result was observed both in the disposable comparison and the normal installed app. The alternate WineCX engine, disabling the GPU/software rendering, other graphics comparisons, and removing the native helper did not establish a working solution. Temporary comparison environments were removed. Unknown browser versions are not patched; restoring the same verified build is handled at normal launch. This is a launcher fix, not evidence that all Ubisoft games or account flows work.

Implementation: [UbisoftBrowser.swift](../Sources/NokcanduCore/UbisoftBrowser.swift). Verification: [UbisoftBrowserTests.swift](../Tests/NokcanduCoreTests/UbisoftBrowserTests.swift), including real official bytes supplied locally rather than committed. Checkpoints: `9ea20ac` (component/setup) and `0d7fc29` (portable integration-test input). The recorded full suite completed 173 tests with five optional skips and no failures.

### EA app — retain its working client while fixing shared setup paths

The official MSI's supported symlink option and package metadata resolved the bootstrapper failure. Matching bundled C++ libraries, Microsoft's shader compiler, DXMT/cross-process support and borderless presentation addressed the tested client startup/rendering issues. Game setup uses the original downloaded prerequisite/DLC commands; download-manager status is not fabricated.

EA can restore installer-added `RUNASADMIN` flags. The retained repair is confined to registered EA game roots, backs up values, removes only the standalone token, preserves other flags, and runs again when install/repair restores it. This allowed Populous to launch without the recurring prompt. Do not strip administrator flags from arbitrary publishers or programs.

DAO's `NxCharacter.dll` existed; a dependency was missing. PE-import detection and NVIDIA's pinned official PhysX runtime restored startup. Diagnose dependencies rather than downloading a random DLL matching an error message. BC2 and DAO reached visible gameplay, but their audio issue remains open below.

See [EA implementation details](compatibility-fixes.md#ea-app-installation) and the [dated investigation](investigations/ea-gameplay-audio-2026-10-28.md).

## Game-specific findings stay scoped

- **BF1942:** shader/renderer components are reusable; video-profile commands, verified menu-copy edits and mod-restart handling belong to its built-in recipe. Unknown executable builds must not receive guessed edits. User verified mod activation and match loading on the tested setup.
- **OpenUA:** its `NUCLEUS.INI` VBO/menu-resolution settings resolved the invisible window and tiny menu in the tested edition. Keep those settings in the OpenUA-only component, not generic Wine defaults.
- **BC2:** generic borderless resizing produced an input offset. Its own fullscreen initially aligned input, but later launches still showed cropping/positioning failures. Do not call the display issue permanently solved on the basis of one successful launch.

## Open investigations and boundaries

| Issue | Current conclusion | Next useful evidence |
| --- | --- | --- |
| BC2/DAO repeating and delayed gameplay audio | Unresolved. Menu sound is not an adequate test. Buffer, driver, synchronization, stereo, sample-rate, sound-profile, older-renderer and virtual-device comparisons did not resolve BC2. Most later comparisons were BC2-only. | A recording containing actual sound; measure repeat timing; reproduce DAO separately. [Full trials](investigations/ea-gameplay-audio-2026-10-28.md#audio-trials-and-results). |
| BC2 fullscreen/cropping across launches and app switching | Not consistently solved; smaller window used during audio investigation. | Repeatable cold launch and Command-Tab sequence with window/display coordinates. |
| New browser builds or other launcher workarounds | A hypothesis until the exact app/version is tested. Ubisoft's patch is not a generic CEF default. | Verified binary identity, a controlled comparison, visible rendering, restart/update behavior and Undo. |
| Compatibility beyond startup | Running processes, passing tests and a visible sign-in form do not prove gameplay, audio, input, downloads or DRM compatibility. | Record each tested layer separately, with edition, hardware, engine, renderer and date. |

## Keep this knowledge current

For each new issue, follow the [recording checklist](index.md#recording-new-findings). Add durable findings to the relevant implementation notes and update this status summary; retain detailed unsuccessful trials in a dated investigation. Link tests/commits and explicitly correct earlier conclusions when later evidence contradicts them. Do not promote an experiment to a default merely because it sounded plausible.

## Fullscreen containment is a presentation capability, not a window-style flag

Wine 10 explicitly disables virtual desktop configuration for the native Mac driver. The existing borderless helper changes frame styles and geometry; it does not emulate a display or scale/remap game input. A general resizable fullscreen-in-a-window feature needs a verified presentation backend and renderer/input support, then shared settings/profile integration. Do not enable an ineffective checkbox or claim universal support. The [dated feasibility record](investigations/windowed-fullscreen-feasibility-2026-10-29.md) includes primary-source evidence, the proposed prototype boundary and release acceptance tests. No new mode is implemented or tested yet.

## Shared graphics inference (2026-11-01)

No recognized graphics API is an unknown result, not evidence of DirectX 8–9. Shared PE inspection now includes delay imports and bounded, agreeing sibling-game evidence for generic bootstrap launchers. New automatic selections use Compatibility when detection remains unknown. Existing settings are preserved: use **Check graphics requirements** in Graphics to review and apply a journaled correction; manual launchers retain hash protection and confirmed modes are not silently replaced. The installed Rocket League regression detects DirectX 11 behind `Launcher.exe`; gameplay is not verified. See [investigation, scope, migration and Undo](investigations/graphics-detection-2026-11-01.md).

## LAN discovery is separate from direct joining (2026-11-01, resolved on Windows host)

The tester disabled the Windows host’s virtual Ethernet adapter and confirmed that the Mac now sees its Battlefield 1942 LAN game. This establishes virtual-adapter involvement, not the exact socket binding/routing mechanism. No shared Wine broadcast patch or Mac firewall change was required. Do not automatically disable adapters for other users or games; inspect physical/virtual interface bindings first. Undo is re-enabling the same host adapter (the discovery failure may return). See [evidence, scope and Undo](investigations/lan-discovery-2026-11-01.md). The reusable read-only query tool has two passing local UDP tests; post-change joining/gameplay and other games were not retested.

## BF1942 Internet directory is separate from LAN discovery (2026-11-01)

Confirmed: the verified installed executable points to non-resolving `master.bf1942.sk`; the community master `master.bf1942.org` answers TCP 28900. The built-in BF1942 menu/mod-restart copy generator now replaces both verified padded hostname slots, preserving the original executable. Existing journal-owned copies migrate only with an unedited managed launcher and while the game is closed; explicit settings remain intact. Combined recipe Undo is available in Display. The old five-byte-only description below/above is historical: the current generated copy additionally changes six hostname bytes across two slots. Full suite: 203 tests, 6 skipped, zero failures. The tester confirmed LAN browsing after disabling the Windows host’s virtual adapter. The first Internet correction failed because it changed only one of two hostname slots; after the two-slot revision, the tester confirmed that Internet servers appear. Browser population is verified; public joining/gameplay has not been retested. See [hashes, evidence, migration and Undo](investigations/bf1942-internet-browser-2026-11-01.md).

BF1942 follow-up: the first installed Internet correction was incomplete because there are two identical old-hostname strings. Runtime tracing confirmed the browser still used the second. The revision updates both verified slots and asserts that no obsolete hostname remains, with a new full-file output hash and migration from the first attempt. The revised 203-test suite passed before installation; the tester then confirmed that Internet servers appear in the installed game. Windows reportedly works with the same game folder, but its resolver/hosts settings and launch target were not compared. See the dated investigation for the failed first comparison; do not reinterpret this game-specific endpoint correction as a universal Wine networking patch.

Final verification (2026-11-01): user confirmed both LAN discovery (Windows virtual adapter disabled) and Internet server-list population (two-slot BF1942 master correction). Preserve the distinction between host-wide adapter configuration and a game-specific directory endpoint correction. Do not extend the BF1942 hostname patch to unrelated games; apply shared diagnostic and migration protections wherever relevant. Public-match joining/gameplay and other games were not retested.

## Shared legacy networking and profile completeness (2026-11-01)

The optional `ipx-networking` component installs checksum-pinned IPXWrapper 0.7.2 through the common protected installer for eligible private 32-bit games. It is not tied to ROM2’s name. Existing differing files/links are refused, native DLL rules are private to the game, and normal Undo preserves unrelated settings. ROM2’s engine returned Winsock 10047 without it; local IPX send/receive and legacy DirectPlay initialization passed with it. Basic TCP/IP passed with and without the wrapper. The tester subsequently confirmed ROM2 hosting and cross-machine TCP/IP joining. Native-IPX discovery against the unchanged Windows 98 VM remains unresolved; see the native-IPX investigation below.

Saved/shared profiles include this trusted component ID automatically; the separate live service allowlist was also updated and checked against all 11 current fix IDs. New fixes must pass both app round-trip tests and service allowlist/normalization checks (`Tools/profile-check/`); do not silently lose a fix during sharing or publish DLL bytes/adapter identifiers in profiles. See [evidence, scope, installer protections, profile service change and Undo](investigations/ipx-rom2-networking-2026-11-01.md).


### Legacy DirectPlay IPX hosting requires more than provider initialization

IPXWrapper 0.7.2 exposes legacy send callbacks; Wine 11's builtin DirectPlay can
call an unset extended group-send callback on host player creation. The corrected
shared IPX component supplies checksum-pinned Microsoft legacy `dplayx.dll` and its matching provider/session helper in the private 32-bit system directory,
with an owned-file/settings migration, unchanged profile ID and normal Undo.
Always test Open/CreatePlayer, not only DirectPlayCreate or AF_IPX socket loopback.
See [the ROM2 investigation](investigations/ipx-rom2-networking-2026-11-01.md).


### Installation progress must not own the whole library

A modal installer sheet blocked unrelated games even while setup ran as a separate
Windows process. Installation now has its own window and an app-owned model, so
closing/reopening progress retains the executor, log and in-flight work. Only
completion or explicit removal clears the session. Keep every setup entry point
on this shared path; test library interaction with progress open, plus close/reopen.
See [the investigation](investigations/nonblocking-installation-2026-11-01.md).


### Preparing a destination is insufficient unless setup uses it

An external-drive link at `C:\Games\<name>` did not influence GOG's default
`C:\GOG Games\<title>`, causing a second full transfer. Recognized Inno installers
now receive their documented `/DIR=` argument for the verified prepared folder.
Unknown formats keep interactive setup and an explicit destination instruction;
retain safe relocation for paths the installer/user still chooses differently.
See [the destination investigation](investigations/installer-destination-2026-11-01.md).


### Native Ethernet IPX: gameplay verified; shared optional component

The tester confirmed native IPX discovery, joining and gameplay from unchanged
Windows 98 into Mac-hosted ROM2, with the Mac on Wi-Fi and the Windows host on
Ethernet. A cable is not required for that tested setup. Wine needed its omitted
wpcap module, Darwin immediate/nonblocking capture translation and a real
`pcap_getevent` implementation. Capture alone was insufficient: IPXWrapper’s
DirectPlay provider uses a different discovery protocol from the original Microsoft
provider. The optional shared `native-ipx-networking` component uses the compatible
private Microsoft provider plus the matching capture module. Normal UDP IPX remains
available. Runtime enablement is private 32-bit Wine 11 only; SPX is unsupported.

The new component has guarded file/registry ownership, base-component dependency,
local LAN-adapter and portable frame choices, generated-launcher integration and
normal Undo. User-launch-only packet authorization is session-bound: access remains
available until the last native-IPX game closes, with no fixed match timeout.
Profiles do not grant packet access. Profiles include the native ID and schema-2
`nativeIPXFrame`, never MAC/interface/permission state. The shared validator supports
both and all 12 fix IDs; native frame round trips and invalid inputs were checked.

The signed 0.12.2 development update and guarded ROM2 migration are installed.
The complete pre-adapter suite passed 212 tests with seven optional skips; all ten
focused native tests passed after the adapter correction, including official-package
installation and migration/Undo. macOS can redact a Foundation-launched ifconfig
MAC to 02:00:00:00:00:00, so the shared code now reads the actual adapter identity
through a fingerprinted Wine adapter reader. Only unchanged owned placeholder
settings migrate; original Undo values, manual edits, frames, saves and content
are preserved.

The tester confirmed normal permission approval opens ROM2. After game closure,
the session manager exited, removed its state and restored BPF ownership to
root:wheel 0600. The final discovery failure was traced to a VM snapshot restoring
NAT mode. With the VM bridged again, the tester confirmed discovery and joining in
both hosting directions. Earlier Mac-hosted gameplay also passed. No VM game or
system DLL changes were required. Record bridge mode when diagnosing snapshot
regressions; local capture tests alone do not prove peer connectivity. Other games
use the same optional infrastructure but still need their own interoperability test.
See [confirmed evidence, failed comparisons, migration and Undo](investigations/native-ipx-mac-2026-11-01.md).


### External game folders: native entry identity and honest runtime sizing

A moved Battlefield 1942 failed because macOS attributed its script-only app to
/bin/bash and denied removable-volume access to shasum without a prompt. The shared
native entry retains the game's identity, preserves the script and lets macOS ask
normally. After approval, the tester confirmed Battlefield opened. Closed owned
custom/recognized recipe launchers migrate safely; edited scripts/helpers/plists
are preserved, and the private record supports guarded Undo. Fresh general installs
and Steam shortcuts use the same entry. Startup receipts and a shared observer
turn early launcher failures into visible errors with bounded log detail; pending
permission/sign-in dialogs remain waits, not failed launches.

Move To on game-files-only filesystems keeps Wine and the private Windows setup
locally. The old UI showed private APFS blocks as allocated size (Battlefield about
17 MB instead of 1.94 GB), obscuring this runtime. Usage and move-capacity estimates
now count allocated blocks without following external links; deletion savings keep
private-block semantics. Shared APFS clones can make removal savings smaller than
allocated app totals. Game files were verified on Elements (Battlefield 4.82 GB);
no runtime/content deletion or reformat is required. See the
[confirmed launch, storage, migration and Undo investigation](investigations/external-game-launch-storage-2026-11-02.md).


### Verify clean packaging inputs, not only a prepared developer tree

CI's three native-adapter unit failures on `4cf2429` depended on a prebuilt adapter
reader available only on the developer Mac. Fake-Wine tests now supply explicit
packet-package fixtures; native entry tests build their helper from source. Real
package interoperability remains opt-in. Verify the test-before-build order in a
fresh tree and the GitHub result. See [the CI investigation](investigations/ci-clean-tests-2026-11-02.md).


### Microphone off must cover setup and capture, not just enumeration

**Follow-up correction:** Zero Hour proved the earlier prompt guarantee incomplete. Off also requires omitting the macOS microphone declaration, and the guard must cover Core Audio’s legacy device APIs. On preserves normal eligibility and input forwarding. Shared-client consent follows the responsible parent; do not mistake an enabled parent’s capability for permission to capture in an Off child. See [confirmed evidence, failed alternatives, migration and Undo](investigations/microphone-playback-permission-2026-11-02.md).

The microphone flag was exported after an earlier Wine setup call, audio-follow
registered input listeners regardless of the switch, and cached endpoints could
reach capture EnableIO. Shared Steam also omitted its per-game microphone choice.
The shared correction applies explicit policy before Wine calls, propagates it to
tools/child environments and per-program settings, and blocks input queries,
listeners and capture setup while preserving output. Steam-client consent is a
separate opt-in from each game's switch. Existing explicit choices and manually
edited scripts are preserved; unchanged generated scripts/helpers migrate normally.
A separate Wine 11 probe reported zero inputs and four outputs with microphone off;
hardware-free native tests verify both policy states. The tester confirmed no microphone prompt on a fresh launch. Saved prefix/program
policies also enforce off when a child drops the inherited environment; a separate
output-only probe passed with the environment flag removed. TCC capability checks
can still occur during output-only use and do not establish input capture. The full
suite passed 233 tests with seven optional skips. See [scope, evidence, migration and Undo](investigations/microphone-off-enforcement-2026-11-02.md).

### Shipped recipes are editable defaults, not a settings lock (2026-11-02)

Recipe installations lack `CustomGameConfig`; do not use its presence as a proxy for movable content or configurable Wine settings. Resolve the recipe's dedicated content folder centrally and retain specialized launch methods when layering user overrides. In particular, Zero Hour must keep the tested .NET `Launcher.dll` path by default. Marked additions must normalize back to the recognized launcher for migration, display and repair checks. Preserve manual edits. Test ExFAT content relocation with the existing C-drive link, return moves, literal shell arguments, performance reads, and profile Undo. See [the confirmed investigation](investigations/recipe-storage-settings-2026-11-02.md).

### Live microphone consent must account for cached endpoints (2026-11-02)

The earlier hidden-device implementation is correct for startup isolation but prevents enabling a microphone in an already-running Wine process: Wine caches its endpoint list. Live mode separates read-only discovery from capture authorization. Keep HAL playback's legacy query guard and Off purpose-metadata removal; enforce permission at EnableIO, active capture Stop/Start and Render. Read policy off the realtime thread and serialize unit disposal against background changes. Save only the microphone choice while a game runs, preserving launcher bytes, ownership hashes and unknown settings. A same-process scratch-prefix test confirmed refused startup, real samples after On, stopped delivery after Off, and resumed samples after On. See [verification, limitations, migration and Undo](investigations/live-microphone-switch-2026-11-02.md). Older reports of zero inputs while Off describe the pre-live mode, not the new discoverable-but-blocked mode.

First-use caveat: macOS caches missing purpose metadata in a session started Off. Adding it mid-session did not prompt in the fresh-identity test; first authorization may require one close/reopen with On. The no-restart capture test used an already authorized identity.

### Preserve program identity before Wine rewrites argv; keep polling off the UI (2026-11-02)

A per-program microphone policy must not repeatedly resolve `_NSGetArgv()[1]`: Wine removes its loader argument and can overwrite the argument strings. Copy the executable identity in an early constructor, then read its mutable policy separately. A private-prefix On capture test does not validate routing under a shared prefix's blocked default. Also, synchronous process scans on a repeating UI timer can make every click beachball; coalesce one background status pass using one shared process snapshot. Repair must restore owned audio/input helpers in the owning host before shared-shortcut early returns and report that loaded processes need reopening. See [evidence, scope, migration and Undo](investigations/shared-microphone-routing-ui-repair-2026-11-02.md).

Installed validation: the tester confirmed working CS2 voice input and live microphone switching after the shared identity fix. The full suite passed 248 tests with ten optional skips.

### macOS closed sockets can become false Winsock exceptions (2026-11-02)

A BF2Hub login hang can occur after TCP authentication has already connected, while a later GameSpy HTTP request waits on a gracefully closed socket. Independent loopback tests reproduced Darwin's closed-socket urgent-event indication being exposed in Winsock's exception set. The shared helper now normalizes only confirmed clean TCP half-closes inside wineserver, preserving real urgent data, refused connects, resets and errno. It avoids changing game renderers, server protocol or account endpoints. Synthetic tests passed on Wine 10 and 11 and both Windows architectures. After activation, the tester confirmed actual BF2Hub login and a populated server browser; joining/gameplay remain a separate check. See [scope, evidence, migration, profiles and Undo](investigations/wineserver-closed-socket-readiness-2026-11-02.md).


### Helper activation, process-scan failure and companion recovery (2026-11-02)

An installed helper hash does not prove live Wine processes loaded it. Track the embedded helper build with PID plus kernel start time, include daemonized wineserver children through both poll and kqueue (Wine 11 can bypass poll), and compare against both the installed bytes and current bundled build. Show restart-needed separately from Repair-needed; never restart a working game automatically. A failed or overlapping process scan is unknown, not evidence of exit: retain prior UI running state, suppress cloud-save exit uploads and refuse closed-game mutations. Perform scans outside the cache lock and UI actor.

Repair now checks the shared helper, screen tool, native app entry, generated Wine wrappers and installed compatibility companion binaries. Preserve manually edited launchers/entries and linked destinations. Store hash-verified recovery copies only for small journal-owned companion binaries; restore missing files only with verified payloads, and report unavailable recovery or external edits rather than claiming success. Capture wrapper hashes after signing and store them outside the signed wrapper. See [scope, migration, evidence and Undo](investigations/helper-activation-repair-hardening-2026-11-02.md).

BF2 follow-up: the tester confirmed Internet account login, populated servers, joining a multiplayer match and moving around. Real Wine 10/11, 32/64-bit closed-socket tests now run in CI with pinned engine archives, synthetic loopback responders and disposable prefixes; refused connections, urgent data and resets must stay visible. Extended sessions/all anti-cheat configurations are not established by that result.

### Storage settings performance (2026-11-03)

A detached disk scan can still be expensive if every settings appearance repeats all categories, blocks presentation on the slowest category, and eagerly builds every row. Load only the selected Storage section, virtualize long lists, show names before sizing, and reuse recent session estimates with explicit Refresh. Coalesce scans and guard both invalidation and superseded completions; canceled UI requests must not publish into another section. Keep folder-capacity queries and cleanup off the UI thread, and revalidate cached orphan rows before Trash. Preserve storage accounting definitions and move safety checks. See [scope, cache behavior, verification and Undo](investigations/storage-browser-performance-2026-11-03.md).

### Storage location coverage must be shared (2026-11-03)

The Games inventory and game-detail summary must not maintain separate location rules. Resolve launcher registration/manifests and known native install data as well as private linked content; a selected hub executable can be outside the actual game directory. Keep discovery bounded to dedicated game containers, deduplicate canonical roots, and exclude separately listed game content from shared launcher inventory rows. Unknown/unavailable game content is an incomplete estimate, not a complete tiny-app total. Moves must invalidate session measurements even when the app path/config is unchanged. [Evidence, scope, migration and Undo](investigations/storage-game-location-accounting-2026-11-03.md).

### Installer media is not a permanent game drive

Wine may map a mounted native installer image into otherwise unrelated private environments. Never infer safe removal solely from an offline `/Volumes` path. Track only newly created mappings proven to belong to an attached disk image during managed initialization/update, preserve explicit mappings and game/registry references, and clean up unchanged link pairs only in reliably closed environments. Unknown historical mappings require explicit authorization. Record recovery before unlinking; Undo must not overwrite a reused letter or block the UI. [Evidence, migration, protections and limits](investigations/automatic-installer-drives-2026-11-03.md).

### Store completion must update the library independently of store views

Use local installed-game readers in one background discovery path, with a single in-flight scan and a bounded poll interval. Add by stable product/host identity, never by display name; share an idempotent creation transaction with manual Add. Preserve existing settings and intentional removals, distinguish offline folders from uninstalls, and avoid recreating shortcuts on disconnected app libraries. A retained installer should notify the library after its self-check, without requiring window dismissal. [Implementation, evidence, migration and Undo](investigations/automatic-store-game-discovery-2026-11-03.md).

### Wine selection is explicit, scoped and persistent

A global installation default must not migrate existing games or unfinished installs. Snapshot it when new work starts, preserve legacy resume semantics and allow a per-install override only before preparing Wine. Game dropdowns resolve the actual Windows host, clearly state shared-client scope, keep the existing rollback transaction and record fresh selected-runtime provenance for Repair. Use checksum-verified official Sikarugir engines from Wine 10 onward with the verified wrapper; preserve dependent-feature requirements and cache entries needed by defaults/unfinished work. [Design, validation, migration and Undo](investigations/wine-version-selection-2026-11-03.md).

### Saving desired settings must not require restarting a game

Persist typed changes separately from applying them. Active/unknown Windows sessions defer safely, idle infrastructure can close without relaunching a game, and fresh process evidence must authorize mutations. Keep pending state outside active app bundles; a live clone rejected new bundle-internal writes. Reuse one application path for Play and app icons, serialize application while allowing further saves, preserve failures for retry/discard, and show requested/pending values. Live microphone/mouse controls keep their immediate behavior. [Evidence, migration, tests and Undo](investigations/deferred-game-settings-2026-11-03.md).

## App updates need independent recovery (2026-11-03)

Save a verified Nokcandu app copy before both upgrades and rollbacks. Use one replacement path for local backups, verified published releases and developer installation; never proceed after a wait timeout. A UI-only rollback is insufficient for a release that cannot launch: keep a separate recovery command/helper outside the replaced app. Preserve game/runtime/settings data, refuse stale plans and keep damaged originals for investigation. Signed-resource fingerprints detect resource-only changes as well as executable changes. See [app-version rollback](investigations/app-version-rollback-2026-11-03.md).

## Test engine upgrades with existing identity wrappers (2026-11-03)

A scratch-engine self-test and a historical Wine 10 selection do not cover Wine 10 → 11 with an existing Wine 10 game wrapper. Upgrade preflight must run the new loader directly, retaining privacy policy. Both helper redirection paths must reject stale wrapper engine stamps, and utility classification must accept `wineboot`/`cmd` before `.exe` resolution. The Falconeer clone reproduced the reported ntdll path failure and verified upgrade plus exact engine/registry rollback after correction. See [stale-wrapper investigation](investigations/wine-upgrade-stale-wrapper-2026-11-03.md).

## Distinguish blocked capture from suppressed consent (2026-11-03)

A refused input-open call, Off policy and previously allowed OS permission do not prove a fresh launch will avoid a microphone dialog. The Falconeer report demonstrates the gap. Trace the earliest consent-requesting call and check fresh identities; record the difference between a silent OS refusal and no request at all. The unresolved prompt is disclosed in both 0.12.3 and 0.12.4; the former 0.12.4 target was not met. No new fix version is promised; see [the open investigation](investigations/microphone-off-prompt-2026-11-03.md).

## Launcher architecture is not game architecture

A 64-bit borderless launcher can start a 32-bit DirectX 8 game: the Moongamers BF1942 installation reproduced a false compatibility refusal. Resolve only an unambiguous, directly evidenced adjacent DX8 target inside the managed folder; preserve the selected launcher. Artwork selection is independent of program selection and must not regenerate launchers or change arguments. See [evidence, scope, tests and Undo](investigations/launcher-dx8-and-icon-editing-2026-11-03.md).

BF1942 resolution-only receipts must not own the launch program. The save guard now distinguishes these from the recommended menu-copy recipe, and Undo preserves later program choices. Recognizing the known Borderless1942.exe wrapper, retaining content validation, and resolving receipt-owned Undo paths keep recovery reachable without offering BF1942 recipes to unrelated programs. The saved pending request remains retryable. Nine focused launcher/icon/profile regressions passed.

Profile application must share one complete operation across catalog/local profiles and note snapshots. Notes previously restored settings without installing listed components. Both UI paths now use `Profiles.applyComplete`, which returns explicit partial-result reasons and tracks newly added compatibility components for Undo, preserving earlier installations. The focused component/apply/reapply/Undo regression passed. Cinematic/LAV keeps its separate component Undo. [Investigation](investigations/launcher-dx8-and-icon-editing-2026-11-03.md).

BF1942 Moongamers menu crash at `0x007fbeb2` was resolved in testing by changing the active profile’s `game.setHardware 1` to `0`; online match joining also succeeded. This establishes a hardware-audio workaround, not its internal root cause or a renderer defect. Optional `bf1942-software-audio` applies it only to BF1942’s safely identified active player profile, preserves unrelated audio settings with key-level Undo, and is captured/applied by profiles. Reapply after changing player profiles. Original diagnostic settings are retained locally. [Evidence and limits](investigations/launcher-dx8-and-icon-editing-2026-11-03.md).

Final combined verification: 335 tests, 14 optional skips, zero failures; required Wine/IPX production package built and installed through app-only recovery, with strict/deep signature verification. Installed UI shows independent icon editing, BF1942 software sound and reachable display Undo. No live profile or game settings were changed during UI verification. BF2 Spaces input and microphone-Off prompts remain outside this fix.

A built-in compatibility fix must be accepted by both the app and the separate profile catalog validator before users share it. The missing `bf1942-software-audio` catalog ID rejected issue 22 as “unknown fix”. Companion `8005d70` adds it, gives explicit unknown-ID errors and enables revalidation; the issue is now valid and in the published catalog. App CI checks all 13 IDs against the companion source allowlist without executing downloaded code. [Evidence and scope](investigations/profile-validator-parity-2026-11-03.md).

BF2 native-fullscreen Space-away/back input loss remains unresolved. A deferred focus re-offer candidate passed native safety tests but failed the actual game comparison; minimizing/restoring recovered controls. The tester reported better behavior with BF2’s resizable virtual screen Off and deferred the investigation. The temporary driver and active build/source candidates were removed; no shared focus fix was shipped. Preserve the working Off setting and do not claim the first candidate solved the issue. [Findings and cleanup](investigations/fullscreen-space-input-2026-11-03.md).

November 4 profile follow-up: an isolated end-to-end run installed all five BF1942 profile components from actual pinned packages and built helpers, applied resolution-only settings, verified matching PE DLLs/receipts and profile capture, then successfully undid the operation with original sound/display settings, program and environment restored. This tests the shared `applyComplete` installation path without launching a game. It supports the missing-component bug fix, not a guarantee that all profiles work with every game. See [verification details](investigations/launcher-dx8-and-icon-editing-2026-11-03.md).

## Drain deferred work on idle observation (2026-11-04)

A durable setting queue with launch preflight is incomplete if normal session polling never applies work after exit. Use the same protected executor from an independent background monitor, retain active/unknown-session deferral, and recheck activity between operations. Coalesce polls and remember failed request sets to avoid repeated downloads/errors. Pending-control indicators must compare desired values to persisted settings rather than the UI preview, and distinguish host-wide settings from per-game settings. See [idle application](investigations/pending-settings-idle-2026-11-04.md) for scope, verification and Undo.

## Verify the actual CI toolchain and terminal network errors (2026-11-04)

A local test pass is not evidence that GitHub CI passed. Non-sensitive stage markers localized an older-runner XCTest crash to the pending monitor's async call; replacing default async callback values with nil injection and direct production calls passed the runner's full test step. Keep callback behavior covered rather than removing the test. A nonblocking connect probe must distinguish an immediate terminal refusal from an asynchronous failure notification; checking only select can reject valid synchronous error delivery. The earlier log lacked the initial connect result, so do not present that explanation as retrospectively proven. [Investigation and verification](investigations/ci-pending-monitor-and-refusal-2026-11-04.md).

## Label actual state, not unexplained development status (2026-11-04)

The installer’s unconditional Preview badge had no behavioral meaning and confused real installation progress. Removed it from the shared header for all installation flows; no state migration is required. See [installer notes](investigations/nonblocking-installation-2026-11-01.md).

## Scope shared-launcher components to registered game programs (2026-11-04)

A shared prefix is not a reason to block all compatibility components. Resolve a dedicated registered game root and actual PE program, keep receipts and DLL rules on its shortcut, and apply them before DLL search initialization through complete-path routing. Whole-folder removal rules are too strict for games nested inside a client; component validation must instead ensure the client is outside the selected game root. Receipts must keep targeting stable across UI renames. Treat incomplete installs as inactive recovery records, and never export them as working profile fixes. Shared profiles must not redirect game graphics to client settings or restore unrelated shared preferences that they never changed. See [implementation and evidence](investigations/shared-launcher-compatibility-2026-11-04.md).

## Request platform-specific runners only for platform-specific work (2026-11-04)

A scheduled engine watcher failed before executing any step because GitHub could not supply its hosted ARM Mac. Retrying succeeded. Run version discovery on a general runner and request macOS only for a genuinely needed native build; do not classify runner-capacity failures as product build defects. [Evidence](investigations/ci-pending-monitor-and-refusal-2026-11-04.md).

## Poll cheaply, rarely in the background, and never on the main thread (2026-11-04)

A 3-second status pass that hashed helper libraries and built file URLs for every process on the Mac cost ~25–40% CPU while idle and competed with games. Ownership tests must be string comparisons against a precomputed real path (remember `/private` prefixes and symlinked apps), hashes must be cached by file identity, and expensive passes should run on change events (app launch/quit, drive mount) with slow background polling. Library scans and anything reading per-game files must stay off the main actor; publish values only when they change. [Measurements](investigations/space-efficiency-moves-2026-11-04.md).

## Report clone-aware sizes and bound every safety copy (2026-11-04)

Each Wine app's engine is an APFS clone, so allocated size overstates what a game uses (BF2: 2.9 GB allocated, 12 MB unique). Show unique size and the shared part separately. Restore points, roll-back engines and logs need limits and an owner: restore points cannot cross drives, so a move must relocate or replace them, and orphaned sets must be offered for deletion. ExFAT drives with large clusters can multiply small-file games several times; suggest an APFS volume rather than reformatting. [Details](investigations/space-efficiency-moves-2026-11-04.md).

## A move must update every record that names the old path (2026-11-04)

Saved install progress kept the old app path, so moved games looked unfinished and the installer resumed a stale record; background writers that started before the move recreated a ghost folder at the old path. Moves now relocate install records, maintenance skips games being moved, settings writers refuse to create a missing app, and existing ghosts/records are reconciled. Launchers whose path many records share move with a link left behind instead of rewriting every reference. [Details](investigations/space-efficiency-moves-2026-11-04.md).

## Signing continuity and real Wine registry fixtures

A configured keychain hidden by restricted execution must fail a build, not silently downgrade it to ad-hoc and lose the user's grants. Reuse the existing signing identity and verify incoming code against the installed requirement. Two changed test binaries have the same certificate-bound DR; full-app/TCC verification remains distinct. Wine persists CurrentControlSet as a registry link: offline edits must resolve its UTF-16 target, not create literal shadow children. Realistic ControlSet002 fixtures exposed the defect; reliable process observation is required before migration. [Evidence and open gates](investigations/signing-routing-sidebar-drives-2026-11-10.md).

Explicit Gyro-off holds now gate separately opted-in head motion and reset its transform during pause. Construct headphone-motion managers only after user opt-in, never merely to render settings or stop a disabled owner. Shared footer layout must reserve physical list space, rather than relying on sidebar inset underdraw behavior.

An explicit native controller choice must outrank automatic profile-driver adaptation. Shared profiles previously forced Xbox even for a game's explicit native selection; change only Automatic's resolution, and disclose that native routing bypasses the SDL controller remapper. Alias repair alone cannot fix a precedence bug. New tests cover a shared profile driver with explicit native plus actual ControlSet migration.

The installed signed app verifies normally and already recognizes Accessibility without a refresh; a restricted codesign verification failure was a keychain-context limitation, not justification to weaken certificate requirements. Installed sidebar/search tests verified section-first ordering, separate footer, Command-F, filtering and clear/reset.


## Scope SDL interception to Wine's caller

The empty native-controller panel was reproducible with real Pro Controller
hardware even after native policy/registry repair. An empty-prefix comparison
separated device access from helper interference: native IOHID plus no helper
registered Pro Controller; the full helper failed without any profile state.
A forwarding-only hook still recursed; stack sampling showed repeated
SDL_WaitEventTimeout_REAL, and scoped tracing showed SDL's own dlsym lookup before
Wine's. Only intercept lookups originating in winebus.so / winebus.sys.so; allow
SDL's internal dispatch and unrelated callers to keep original addresses.
The actual-helper fake-library regression fails the old hook and passes the
caller-scoped fix, including ordinary game processes. The installed real Steam
prefix and actual panel now enumerate Pro Controller 057e:2009 through DirectInput;
an isolated SDL/Xbox comparison also enumerates XInput. Original Steam hardware,
actual buttons/gyro and game acceptance remain separate. Existing running Wine
processes must exit naturally to load the helper update. [Comparisons, migration
and Undo](investigations/signing-routing-sidebar-drives-2026-11-10.md#reproduced-native-detection-failure-and-scoped-sdl-fix).

Actual changed-code updates using the same existing certificate retained effective
Accessibility without another grant. Verify the running executable path: duplicate
workspace app copies can make an otherwise valid UI observation ambiguous.


## Verify the actual renderer before applying upstream workarounds — November 11, 2026

BF2's selected Older 3D mode was overridden by an already-installed DirectX 8 compatibility component to a legacy DXVK-Sikarugir 2.3 library. Its actual graphics log lacked the later upstream BF2 focus-loss default even though the ordinary renderer bundle was newer. Inspect effective launch exports, runtime log and option support together. Keep this proven game-specific compatibility setting scoped and opt-in, preserve explicit options, and distinguish a supported candidate from verified gameplay. [BF2 evidence and tests](investigations/bf2-deployment-menu-2026-11-11.md).


## Compatibility receipts must survive maintenance and queued edits — November 11, 2026

Live BF2 verification caught an Installed receipt whose owned setting disappeared in a later generated settings write. Read current disk configuration before automatic launcher/helper regeneration; preserve installed component requirements when applying an older queued full-custom edit. Reconcile only known receipt-owned keys and retain manual-launcher hash protection, running-session checks and explicit component Undo. Actual queue/installation/stale-snapshot/repair/Undo regressions pass. Final live flag and launcher append survive restart and Play. [Evidence and limits](investigations/bf2-deployment-menu-2026-11-11.md).


Legacy BF2 transport follow-up: supported option names do not prove support for inline DXVK_CONFIG. This installed Sikarugir fork requires DXVK_CONFIG_FILE; actual D3D9 initialization confirmed the file and exact BF2 section are parsed. The component now uses a journal-owned scoped file and Windows path, with explicit-user-file conflict refusal. Foundation can leave parent symlinks unresolved for nonexistent leaves: resolve the valid directory before constructing a new settings filename, while separately refusing leaf links. See the superseding BF2 evidence above.


Preserve owned environment/DLL requirements at the central ordinary save boundary as well as stale-snapshot callers; otherwise a new or overlooked writer can drop installed component keys again. Explicit component Undo bypasses that narrow safeguard, and non-environment config fields retain their prior semantics. Full 589-test suite passes with 19 documented optional skips. BF2's selected DXMT mode actually loaded WineD3D/OpenGL for its D3D9 game process; use actual module/log evidence for renderer comparisons.

### Preserve the stock controller runtime dependency

Wine's controller bus dynamically loads SDL by configured SONAME. An engine can contain both an obsolete unversioned SDL2 and a newer versioned SDL2 compatibility runtime. Header detection and “SDL enabled” do not establish the right runtime. Match the stock module dependency, validate the actual install name and generated configuration, and test isolated Windows enumeration with connected devices before packaging. The wrong library produced an Apple Pro alias and omitted converted Pro/Steam XInput slots. [Controlled comparison, scope and Undo](https://github.com/seastwood/Nokcandu/blob/main/docs/investigations/controller-priorities-2026-11-11.md).

### Mouse buttons must share the movement coordinate contract

Wine's ordinary Mac mouse-button handler adds absolute movement. A controller-relative movement followed by a CGEvent at the frozen Mac pointer therefore jumps even when button-event deltas are zero. Use a capability-gated button-only Wine queue path, preserve physical mouse behavior, and pin release to the down's process/window. Compile/test the actual patched handler, including all buttons and invalid encodings, rather than testing a duplicate formula. [Contract, evidence and pending game checks](https://github.com/seastwood/Nokcandu/blob/main/docs/investigations/controller-priorities-2026-11-11.md).

### "Background" on macOS throttles network and disk too — never apply it to a process the game depends on

`PRIO_DARWIN_BG` is not just a low CPU priority. Putting every store client in the background while a game is in front also throttled the client the game belongs to, which an online game talks to throughout a match. Decide by Wine environment: the game's own client stays normal, others step back. Give wineserver an explicit high QoS; it serves every thread of the game and inherits nothing from them. [Evidence and what is still unconfirmed](investigations/online-play-and-shader-stutter-2026-11-12.md).

### A 32-bit game on a 64-bit renderer: watch for host pointers

dgVoodoo2 (32-bit D3D9 → D3D11) on DXMT crashed BF2 reading garbage high addresses, with a 64-bit host pointer next to them on the stack. In WoW64 the 32-bit side must only ever receive memory below 4 GB; a translation layer that hands back host memory fails only when something actually reads it. Check the stack for full 64-bit values before blaming a game or a configuration. [Details](compatibility-fixes.md).

### A test that edits user files must refuse to run without its backup

A restart cleared the scratch folder that held a game's profile backup; the next identity check couldn't restore, and left two test lines in the profile (caught and removed, verified by the original's hash). Test scripts that touch a user's files now copy the file, compare the copy, refuse to start otherwise, and restore in an exit trap. Keep the original's hash somewhere that survives, and check it afterwards.


### Windows commit checks see macOS's growable swap

Wine 11 on macOS reports available commit (`GlobalMemoryStatusEx.ullAvailPageFile`) as free + inactive pages plus unused swap from `vm.swapusage` (`dlls/ntdll/unix/system.c`, `get_performance_info`). macOS swap grows on demand, so a 16 GB Mac with 4 GB of swap (0.7 GB free) reported about 4 GB, and Trackmania warned "free up at least 5.0 GB … page_file/committed memory" (November 13, 2026). Replacing `ntdll.so` is not an option: the engines are Sikarugir builds with msync patches that a stock 11.0 `ntdll.so` lacks. The Wine helper (`Resources/rawmouse/commit-memory.c`, in `nokcandu-rawmouse.dylib`) interposes `sysctl` for `CTL_VM/VM_SWAPUSAGE` only and reports swap able to grow to the size of RAM, never into the last 10 GB of free disk on the swap volume, never less than macOS reports — like Windows' system-managed page file. Physical memory figures are unchanged. Applies to every Wine environment when Nokcandu next starts (it refreshes the helper), and to processes started after that (quit Steam or the launcher first). Undo for one environment: `NOKCANDU_MACOS_SWAP=1`. Test: `Tests/BuildScripts/test_commit_memory.py` (the model, and the built helper injected into a probe). Not yet confirmed in Trackmania.

### An update must come from the signer of the running app

November 14, 2026 (from a first security survey after a repository scanner's report was linked publicly). The updater checked the DMG against the SHA-256 GitHub publishes for the asset, that the app inside has an intact signature (`codesign --verify --deep --strict`), and its version. None of that says who made it: a tampered release on the account would have been installed. `AppUpdate.install` now also requires the new app's signing certificate (leaf, compared byte for byte, `AppSigner`) to be the running app's. A running development build (ad-hoc, no certificate) has nothing to compare with and updates as before; an ad-hoc or unsigned update never replaces a signed app. A refused update says so and points to the Releases page for a manual install, which is also the path for a deliberate change of signing identity (for example to Developer ID) and for rolling back to a release signed differently. Verified November 14, 2026: the published 0.12.18 and 0.13.0 DMGs (each matching its published SHA-256), the installed app and a local build all carry the same "Nokcandu Signing" certificate (SHA-256 of the DER `6c6f93ad…cf470ee`), so the check passes for existing users. The CI signing secret must stay the same for this to keep holding. Tests: `AppSignerTests`. Rest of the survey, not yet acted on: the game input sockets in `/tmp` (same-user only; move to Application Support), and telling users that VBAN is unencrypted and that clipboard sync sends the clipboard automatically. Not surveyed: the vendored streaming and crypto code, host reply parsing, store clients, the Wine helper library.

### Release notes for every version an update skipped

November 14, 2026. What's New showed only the notes of the version being installed (`release-notes/v<version>.md`, copied into the app as `WhatsNew.md`), so someone updating from 0.12.15 to 0.13.1 never saw 0.13.0's notes. The app already records the last version whose notes were seen (`whatsNewSeen`). Now `build-app.sh` also copies every notes file into `Resources/ReleaseNotes/`, and after an update the window lists each version newer than the last one seen, up to the running one, newest first under its own heading, ten at most (`ReleaseNotesSelection`, limit chosen by the user), with a line pointing to All Release Notes when older ones were left out. Help → What's New, and an update of one version, show the running version as before. `###` subheadings in notes are now drawn as subheadings (they appeared as literal text). Existing installs: the first update to a version with this change shows everything since their recorded version. Tests: `ReleaseNotesSelectionTests`. The window with several versions has not been looked at on screen.

Follow-up (December 24, 2026): updating from 0.16.11 to the first full 0.17 release would have listed five notes (0.17.1, 0.17.1 beta 1, 0.17.0 beta 1 and the never-released 0.16.12 and 0.16.12 beta 1), repeating the same features and repeating beta-only install advice. A full release's notes already cover its betas, so when the running version is a full release `ReleaseNotesSelection` now lists only full releases; a beta still lists the betas before it. Scope: What's New after an update, in Nokcandu and Nokcanlaunch. Migration: none. Undo: revert the filter; the window then lists betas again. Test: `ReleaseNotesSelectionTests.testAFullReleaseLeavesOutBetaNotes`.

### No built Windows program in the repository

November 14, 2026. `Resources/bonjour/nokcandu-bonjour-service.exe` (the stand-in for a game's Bonjour service) was kept as a built file, which a repository scanner flagged and which nobody could check against its source. It is now compiled at build time by `Resources/borderless/build.sh` with the pinned Zig, like the other Windows helpers. Verified: the old and new programs have the same type (PE32+, console), the same imported libraries and service functions, and each, registered as a service in a fresh Wine 11 environment (`sc create`, `net start`, `sc query`, `net stop`), started, reported RUNNING, stopped and reported STOPPED. Not tried: a Blizzard game with it. Also for the scanner: test helpers named `compile` renamed, and test scripts pass their shell text on standard input rather than with `bash -c`.

### Sockets shared with a game go in a folder only the user can enter

November 14, 2026 (second item of the security survey). The Wine helper (`padmap.m`) listened on `/tmp/nokcandu-pad-<uid>-<pid>.sock` and `/tmp/nokcandu-padfeed-<uid>-<pid>.sock`, and left a `.sock.buttons` note next to the first; Nokcandu sent controller mouse movement, clicks and fed controller input there. Only the same user could write to those sockets, but `/tmp` is shared by every account on the Mac: another account could create a socket's name first (the game's process number is guessable) and receive what Nokcandu sent, or keep the helper from listening. Now both sides use `/tmp/nokcandu-<uid>/`, created 0700, and each checks before use that it is a real folder (not a link), owned by the user and closed to everyone else (`pad_socket_dir`, `PadSocketFolder.isPrivate`); otherwise no socket is made. Application Support was rejected: a socket path is limited to 103 characters, which a long account name exceeds. Migration: Nokcandu still tries the old `/tmp` name second, for a game started before the update and still running (`PadSocketFolder.candidates`); leftovers are cleaned in both places. The fed-controller socket's path is read from the environment's `pad-feed` file as before. Scope: every Windows game with controller profiles or the controller mouse. Tests: `PadSocketFolderTests`; `test_pad_feed.py` runs the built helper and checks that its socket is in the private folder, that the folder is the user's and closed to others, that a message sent there arrives, and that the socket is removed afterwards. The pointer socket uses the same path function but is only made inside a real game; the tester confirmed on November 14, 2026 that a controller works in a game with this build. Also from the survey: the Share the clipboard and VBAN microphone settings now say what they expose (the clipboard is sent on returning to the stream; VBAN is unencrypted).

### Detail pages: the width limit goes inside a full-width frame

November 14, 2026. A stream host's page and a stream profile's page limited the `ScrollView`'s content to 720 points with no full-width frame after it, so on a wide window the page sat in the middle with its scroll bar next to it rather than at the window's edge. The game page already used `.frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity)`; both Streams pages now do the same. Any new scrolling detail page with a width limit needs the second frame. Builds and tests pass; not yet seen on screen.

## Games on an unplugged drive stay in place (November 18, 2026)

Games that run inside Steam, Battle.net, EA or Ubisoft were shown as playable when that launcher's own app was on
the unplugged drive: `GameMover.offlineDrive` only looked at the game's files, which it couldn't read without the
launcher. It now checks the host app (or its link in the games folder) first. Game apps that are entirely on an
unplugged drive were listed in a separate "Drive not connected" section at the bottom; they now stay in their usual
section and position (Favorites, categories, Games or Launchers) as a greyed row. `LibraryOrganizer.remember` keeps
each scanned app's key and launcher flag by name, so order, favorite and category survive unplugging. A game that
has never been scanned with this build is matched to its saved key by name (`local.nokcandu.<name slug>-<4 hex>`), so it
keeps its place immediately. Each scanned game's icon is cached once (64 px PNG, one per game, in Application
Support/Nokcandu/Icons, rewritten only when the app changes) and shown greyed while its drive is unplugged; a game
never seen by this build shows the drive symbol until its drive is next connected.

## Untrusted input is fuzzed (November 26, 2026)

`UntrustedInputFuzzTests` runs random and truncated data through every controller report reader, both VDF readers, shared-profile parsing and links. It found unbounded recursion in both VDF parsers (a deeply nested file overflowed the stack); they now refuse nesting past 64 / 128 levels. Add new readers of outside data to that test.

## A Wine program's arguments change after it starts (November 27, 2026)

Wine starts a program as `wine <program> …` and then rewrites the process arguments so the program is first (`ps` shows `C:\…\Broforce_beta.exe`). Code in the helper that reads `_NSGetArgv()` in its constructor sees the program as `argv[1]`; code that runs after Cocoa starts (the per-game controller map and keyboard routes, `install_pad_game` and `install_key_remap`) sees it as `argv[0]`, with `argc` 1 for a game Steam starts without options. Reading `argv[1]` there skipped `pad-map.tsv`/`key-remap.tsv` for every launcher game: Broforce under shared Steam reported "no profile" to Wine's controller driver every time it came to the front (`pad-active` rewritten to `0`), so its Xbox-presenting profile never ran in Wine; a profile used everywhere hid this, since it skips the lookup. `nokcandu_program_argument` takes the first argument when it names a Windows program, else the second (as the microphone policy already did). Test: `WindowsProcessRoleTests.testPerGameInputRoutingUsesExactPathAndUniqueFallback`.

## An attached disk image isn't a mounted volume (November 27, 2026)

After a restart the games volume's sparse bundle was attached (listed by `hdiutil info`, still held by `diskimages-helper`) but its APFS volume was unmounted: macOS mounted it after a 30-second check of a volume that hadn't been closed cleanly, then unmounted it again within milliseconds. Both login helpers skipped the image because it appeared in `hdiutil info`, and the app only attached images with no mount point, so games stayed "Connect … to play". `diskutil mount` on the volume brings it back and it stays. Check each volume's mount point (`system-entities` in `hdiutil info -plist`, or the device lines in plain `hdiutil info`), not just whether the image is attached; remount rather than attach again, and only attach on the first pass so an image the user ejected stays ejected.

## Two helpers opening the same games volume (November 27, 2026)

A test Mac had a second login item (not created by Nokcandu; set up by hand before games volumes were built in), that also ran `hdiutil attach` on the same sparse bundle at login and on every mount. Two attaches racing while macOS checked a volume that hadn't been closed cleanly is a likely way the volume ended up attached but unmounted (not proven: the log hides which client asked for the unmount). Nokcandu now looks for such login items (`AutoMount.conflicts()`: `~/Library/LaunchAgents`, `/Library/LaunchAgents`, `/Library/LaunchDaemons`; a plist whose arguments, or a small script they run, name a registered image), lists them in the activity log, the Games sidebar and Storage → External Drives, and can turn off the user's own ones (bootout plus a `.turned-off-by-nokcandu` rename, which renaming back undoes). It never changes them without asking.

## Screen layout check before install (November 27, 2026)

A sidebar footer row with a long label pushed the whole main window's layout past its edges (tabs, search and footer off screen), and nothing caught it: the unit tests cover NokcanduCore only. `Nokcandu --ui-check <report>` (Sources/Nokcandu/UICheck.swift) now builds the main window offscreen at its minimum size (860×680) and at 1400×900, in every sidebar tab, with an inert AppModel filled with worst cases (60 games, every third with a very long name, two long login-item warnings, a game selected), and fails if the sidebar's segmented tabs aren't inside the window's content area. `build-app.sh --test` runs it on the bare executable (its settings domain differs from the installed app's) and refuses to package or install on failure. Verified: with the long warning restored the check failed 4 of 16 layouts (tabs ~1,600 pt above the window); with the fix all 16 pass. `NSHostingController.sizeThatFits` did not report the overflow; checking a real NSView's position in a laid-out window did. Extend `UICheck.scenarios` and the sample state when adding sidebar or header content.

## Runs dropped while waiting for a runner, and CI after the rename (December 23, 2026)

Nokcanlaunch's CI failed on every push after the separation. The first run reached "Real Wine 10 and 11 regressions" and stopped with `ci.py: error: Build Nokcandu first.`: `Tools/socket-events/ci.py` still defaulted to `build/Nokcandu.app`, while `build-app.sh` now makes `build/Nokcanlaunch.app`. The default is now `build/Nokcanlaunch.app`. The development helpers (`dev-watch.command`, `dev-watch-agent.sh`, `Tools/dev/install-when-quit.sh`) also quit, installed and opened `Nokcandu.app`; they now use `Nokcanlaunch.app`, and the install-when-quit launchd job is `nokcanlaunch.installwait`, so it no longer collides with Nokcandu's own. The later runs never started: GitHub dropped them after about 15 minutes with "The job was not acquired by Runner of type hosted even after multiple attempts", because Nokcandu and Nokcanlaunch share the account's `xcode-27` runners. The `Runner retry` workflow (`.github/workflows/runner-retry.yml`, the same as Nokcandu's) re-runs CI, Release and (since December 24, 2026, after a dropped `macos-15` cask test in Nokcandu) Homebrew runs whose failed jobs all carry that annotation, up to attempt 3; runs that failed in their steps are left alone. A Homebrew run started by a release writes to the tap only if that release is still the latest, so a late retried run cannot overwrite a newer cask. The release workflow also needs this repository's own signing secrets (see DEVELOPMENT.md, Releasing). Scope: CI and development scripts; no app change. Undo: revert the paths and delete `runner-retry.yml` (or drop `Homebrew` from its list).

## Nokcanlaunch's own icon (December 23, 2026)

Nokcanlaunch shipped Nokcandu's icon unchanged, so the two apps could not be told apart in the Dock, Finder or the menu bar when installed side by side. `Resources/AppIcon.svg` keeps the same cornu-and-controller artwork with two changes: a deep blue tile (`#10263E` to `#04090F`) instead of Nokcandu's dark red, and a rounded play mark on the controller's face, which also shows in the menu-bar icon (that icon has no tile). `Tools/dev/render-icons.swift` re-renders `AppIcon.png`, both transparent versions and `MenuBarIcon.png` from the SVG with macOS's built-in SVG support, at the same sizes and positions as before; no extra tools are needed. Verified: the original SVG rendered this way closely matched the committed Nokcandu PNGs (not byte for byte; a mean difference of about 1/255), the new PNGs' artwork edges match the old ones to within a pixel, and `iconutil` builds `AppIcon.icns` from the new `AppIcon.png` as `build-app.sh` does. Scope: the Nokcanlaunch app icon, menu-bar icon, README and GitHub avatar artwork; game apps keep their own icons, and Nokcandu's icon is unchanged. Existing installs get the new icon with the next update (macOS may show the old one until the Dock's icon cache refreshes). The stale C2PA content-credential block of the original artwork was removed from the SVG, since it no longer matched the file. Undo: restore the previous `Resources/AppIcon.svg` and the four PNGs from git.

## Closing the window: keep running, reopen from the Dock (December 24, 2026)

Nokcandu GitHub issue 25 applies to Nokcanlaunch too, because the app code is shared. With the menu bar icon on, the Dock icon stayed after the window closed, and clicking it, or opening the app from Spotlight, did nothing. With the menu bar icon off, closing the window quit the app. Fix: `MainWindow.swift` (app target). `applicationShouldTerminateAfterLastWindowClosed` returns `false`, and `applicationShouldHandleReopen` brings the main window back when no window is on screen, un-minimizing it or opening a new one through the App struct's own `OpenWindowAction`, which is remembered in `body`. The menu bar's Open command and notification clicks use the same `MainWindow.show()`. A window counts when it is visible or minimized, can become main and is not an `NSPanel`; the menu bar item's windows do not count. In menu-bar mode the Dock icon is hidden (`.accessory`) only when a window closes and none still counts, and shown again when a window opens. The details, the evidence from a test app and the limits are in Nokcandu's `docs/engineering-learnings.md` ("Closing the window"). Scope: every user. Migration: none. Undo: install the previous release.

## A fix added to the notes of an already published version (December 24, 2026)

Nokcanlaunch 0.17.1 was published from d0b58a1; the issue 25 fix and its release note landed afterwards, so the
release had to be deleted, its tag moved and the DMG rebuilt (details in
[the launcher split record](investigations/launcher-split-2026-12-23.md#0171-release-december-24-2026)). Before
adding a change to `release-notes/v<version>.md`, check `gh release view v<version>`: if that version is published,
put the note in the next version instead, unless the release can still be rebuilt before anyone installs it. When
Nokcandu and Nokcanlaunch are released together, publish Nokcanlaunch first, since Nokcandu's notes link to it. Scope: releases. Migration: none; anyone with the
first 0.17.1 DMG should reinstall 0.17.1 or take the next release. Undo: not applicable.

## Homebrew cask description must not name the platform (December 24, 2026)

The Homebrew job after the 0.17.1 release failed at `brew style`: rule `Cask/Desc` rejects a description that names
the platform ("Mac"), so the cask was never installed, tested or written. `packaging/homebrew/nokcanlaunch.rb.in`
(now `nokcandu-launcher.rb.in`) reads "Game installer and launcher with Wine support"; `brew style` and `brew audit --online --strict` pass
with it against the published 0.17.1 DMG on a test Mac. Nokcandu's cask description already passed. Writing the cask
to the tap also needs the `HOMEBREW_TAP_TOKEN` secret, which this repository did not have at the 0.17.1 release, so
`brew install --cask seastwood/tap/nokcanlaunch` does not work until this template change is on `main`, the secret is added and the Homebrew
workflow is run by hand with "Write the cask to the tap" ticked. Scope: Homebrew users. Migration: none. Undo: revert the
description.

## Homebrew cask audit needs a GitHub token (December 24, 2026)

Nokcandu's `v0.17.2` cask test failed at `brew audit --cask --online --strict` with "API rate limit exceeded … (60 limit)": without a token, the online audit's GitHub API requests are anonymous and share the hosted runner IP address's hourly limit with other jobs. The Homebrew workflow's test step now sets `HOMEBREW_GITHUB_API_TOKEN` to the workflow's read-only `github.token`, as Nokcandu's does. Details in Nokcandu's `docs/engineering-learnings.md` ("Homebrew cask audit"). Scope: the Homebrew workflow only. Undo: remove the variable.

## Renaming the app without breaking updates (December 30, 2026)

Scope: the display name, repository, disk image and cask changed to Nokcandu-Launcher; the bundle identifier, executable,
URL scheme, launchd labels and data folder kept `nokcanlaunch`/`Nokcandu` ([rename](rename-to-nokcandu-launcher.md)).
Evidence: the 0.17.1 updater looks for `Nokcanlaunch.app` in the disk image and `AppRollback.info` requires the
`Nokcanlaunch` executable, so changing either would strand every installed copy on 0.17.1. The disk image carries a hidden
APFS clone under the old name at no size cost (measured). Learning: before renaming a self-updating app, list every name the
*shipped* updater checks and keep those; change only what users see.
