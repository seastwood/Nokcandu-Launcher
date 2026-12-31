# Nokcandu-Launcher documentation

The [README](../README.md) introduces the app. This folder holds design notes, implementation references and the engineering record behind them.

## Start here

| Document | Contents |
| --- | --- |
| [Development](DEVELOPMENT.md) | Building, testing and releasing; historical milestones |
| [Engineering learnings](engineering-learnings.md) | Confirmed lessons, the scope of each fix, evidence and open issues. Read this before changing shared behaviour |
| [Compatibility fixes](compatibility-fixes.md) | Component IDs, implementation details, sources, ownership and Undo, migrations, and game- or launcher-specific findings |

## Features and design

| Document | Contents |
| --- | --- |
| [Launcher connection](launcher-connection.md) | The helper side of the file/socket protocol through which Nokcandu's controller profiles reach games: what the helper reads and offers, and how to change it compatibly |
| [Separation from Nokcandu](separation-from-nokcandu.md) | What moved here in 0.17, the new app name and bundle identifier, the kept data folder, the one-time preferences copy and Undo |
| [Rename to Nokcandu-Launcher](rename-to-nokcandu-launcher.md) | What the 0.17.2 rename changed, the identifiers kept for existing installations, and how older copies still update |
| [Launcher notes](launcher-notes.md) | Optional compatibility fixes, display controls, profiles and storage |

## Plans and proposals

| Document | Status |
| --- | --- |
| [Resizable game-window plan](resizable-game-window-plan.md) | Implementation plan: milestones, architecture, input and scaling, rollback and release gates |
| [Gaming roadmap](gaming-roadmap.md) | Proposals reviewed October 2026; not a commitment |

## Testing and release

| Document | Contents |
| --- | --- |
| [Release notes](../release-notes/) | User-facing changes by version |

## Engineering record

Dated investigations and handoff notes. Each is a point-in-time snapshot: where it conflicts with the current source or with [engineering learnings](engineering-learnings.md), the newer source wins.

### Handoffs

| Date | Document |
| --- | --- |
| 2026-11-04 | [Nokcandu development handoff — November 4, 2026](handoffs/development-handoff-2026-11-04.md) |

### Investigations

| Date | Investigation | Summary |
| --- | --- | --- |
| 2026-12-23 | [Launcher split from Nokcandu](investigations/launcher-split-2026-12-23.md) | Remapping and streaming removed, own name and bundle identifier, helper side of the launcher connection kept, preferences copied once |
| 2026-11-20 | [ARM64 engine: state of things and plan](investigations/arm64-engine-2026-11-20.md) | Running games on an ARM64 Wine engine: current state and plan |
| 2026-11-14 | [Handoff — November 14](investigations/handoff-2026-11-14.md) | State after 0.13.2: what is released, confirmed, shipped but unconfirmed and open; install and confirmation cautions |
| 2026-11-13 | [Handoff — November 13](investigations/handoff-2026-11-13.md) | The open Steam Controller trackpad jitter while moving (data, recorder, leads, constraints) and everything done since 0.12.18: streams, VBAN, emulated controllers, fed controllers, rumble, profile recovery, memory fix, verification status |
| 2026-11-12 | [Online play, priorities and shader stutter](investigations/online-play-and-shader-stutter-2026-11-12.md) | Msync confirmed, a game's own store client no longer backgrounded, wineserver priority, what DXMT's shader cache can and can't do for Overwatch |
| 2026-11-11 | [BF2 missing deployment menu](investigations/bf2-deployment-menu-2026-11-11.md) | Supported DXVK focus-loss workaround, opt-in component and acceptance limits |
| 2026-11-10 | [Signing, motion pause, routing and sidebar follow-up](investigations/signing-routing-sidebar-drives-2026-11-10.md) | Permission identity, profile headphone sources, held-output tester, shared motion-off behavior, real Wine routing/enumeration fixes, layout issues and duplicate external-drive investigation |
| 2026-11-05 | [Overwatch 2 and ARM64 Wine readiness](investigations/overwatch-and-arm64-wine-2026-11-05.md) | DXMT shader memory growth in Overwatch 2, and ARM64 Wine readiness |
| 2026-11-04 | [Idle CPU, space management and moves](investigations/space-efficiency-moves-2026-11-04.md) | Measured idle-CPU causes, clone-aware space accounting, restore-point/roll-back/log limits, moved-game install records, split app/files moves, launcher moves and APFS games volumes |
| 2026-11-04 | [Shared-launcher game compatibility components](investigations/shared-launcher-compatibility-2026-11-04.md) | Steam/Battle.net/EA/Ubisoft program isolation, generic fix installation, profiles, recovery and Undo |
| 2026-11-04 | [Release 0.12.4 verification](investigations/release-0.12.4-2026-11-04.md) | Profile/component release scope, migration, known issues and package verification |
| 2026-11-04 | [Apply pending settings after exit](investigations/pending-settings-idle-2026-11-04.md) | Automatic idle application, per-control indicators, shared-host safety and bounded failure retries |
| 2026-11-04 | [CI monitor crash and refused-connection probe](investigations/ci-pending-monitor-and-refusal-2026-11-04.md) | Runner/local differences, callback compatibility and synchronous versus asynchronous Winsock errors |
| 2026-11-03 | [Explicit Sikarugir Wine versions](investigations/wine-version-selection-2026-11-03.md) | Game dropdowns, new-install defaults/overrides, safe resume/Repair behavior and exact rollback |
| 2026-11-03 | [Wine 10 → 11 stale-wrapper upgrade failure](investigations/wine-upgrade-stale-wrapper-2026-11-03.md) | Reproduced ntdll startup error, shared setup/identity correction and exact rollback coverage |
| 2026-11-03 | [Storage game-location accounting across drives and launchers](investigations/storage-game-location-accounting-2026-11-03.md) | Shared game-usage accounting for launcher games on other drives |
| 2026-11-03 | [Storage settings performance and on-demand measurements](investigations/storage-browser-performance-2026-11-03.md) | On-demand measurement and virtualized lists in Storage |
| 2026-11-03 | [Release 0.12.3 verification](investigations/release-0.12.3-2026-11-03.md) | Release gate evidence, packaged components, migration and recovery scope |
| 2026-11-03 | [Profile validator parity](investigations/profile-validator-parity-2026-11-03.md) | Corrected missing software-audio fix ID, explicit invalid reasons, revalidation and app/catalog CI parity |
| 2026-11-03 | [Microphone-Off prompt: 0.12.4 target](investigations/microphone-off-prompt-2026-11-03.md) | Unresolved dialog regression, verified capture blocking, unsuccessful comparisons and release deferral |
| 2026-11-03 | [Launcher DX8 eligibility and icon editing](investigations/launcher-dx8-and-icon-editing-2026-11-03.md) | Mixed-architecture launcher handling, independent EXE icon selection, Undo and separate unresolved BF1942/BF2 reports |
| 2026-11-03 | [Fullscreen Spaces input investigation](investigations/fullscreen-space-input-2026-11-03.md) | Deferred BF2 virtual-screen input loss, failed candidate, safe cleanup and evidence needed before resuming |
| 2026-11-03 | [Save settings without forced restarts](investigations/deferred-game-settings-2026-11-03.md) | Durable pending choices, idle-versus-active process evidence, direct app-icon preflight and safe retry/discard |
| 2026-11-03 | [Automatic store-game discovery](investigations/automatic-store-game-discovery-2026-11-03.md) | Background installation detection, idempotent shortcuts, preserved settings/removal choices and installer completion callbacks |
| 2026-11-03 | [Automatic installer-media drives](investigations/automatic-installer-drives-2026-11-03.md) | Stale image mappings, guarded shared cleanup, existing-installation authorization and Undo |
| 2026-11-03 | [Nokcandu app-version rollback](investigations/app-version-rollback-2026-11-03.md) | Verified local/remote app replacement, independent recovery, preserved user data and failure safety |
| 2026-11-02 | [Wine server closed-socket readiness](investigations/wineserver-closed-socket-readiness-2026-11-02.md) | Synthetic reproduction, server-only normalization, genuine-error/OOB regression coverage and activation/Undo |
| 2026-11-02 | [Shared microphone routing, UI polling and helper Repair](investigations/shared-microphone-routing-ui-repair-2026-11-02.md) | Wine argv mutation, frozen status polling, host-level helper restoration and regression coverage |
| 2026-11-02 | [Recipe storage and user settings](investigations/recipe-storage-settings-2026-11-02.md) | Recipe content moves, editable defaults, launcher preservation, profiles and Undo |
| 2026-11-02 | [Microphone permission during playback](investigations/microphone-playback-permission-2026-11-02.md) | Fresh-identity reproduction, Off/On eligibility, legacy Core Audio queries, shared clients and Undo |
| 2026-11-02 | [Microphone-off enforcement](investigations/microphone-off-enforcement-2026-11-02.md) | Shared bootstrap policy, capture boundary, launcher separation and tests without recording audio |
| 2026-11-02 | [Live microphone control and raw mouse permission explanation](investigations/live-microphone-switch-2026-11-02.md) | Capture stop/resume without a Wine restart, cached endpoint discovery, privacy boundaries and migration |
| 2026-11-02 | [Shared helper activation, status failure and Repair hardening](investigations/helper-activation-repair-hardening-2026-11-02.md) | Central helper generation, installed versus active versions, and Repair |
| 2026-11-02 | [External game launch and storage accounting](investigations/external-game-launch-storage-2026-11-02.md) | Native app privacy identity, visible startup errors, external-drive runtime accounting and safe migration/Undo |
| 2026-11-02 | [Clean-runner CI test dependencies](investigations/ci-clean-tests-2026-11-02.md) | Remove accidental prebuilt-runtime dependencies from adapter and native-entry unit tests |
| 2026-11-02 | [BF2Hub account connectivity investigation](investigations/bf2hub-account-connectivity-2026-11-02.md) | Confirmed TCP reachability and official module checks, failed tracing comparisons, restored startup and unresolved login |
| 2026-11-01 | [Nonblocking installation](investigations/nonblocking-installation-2026-11-01.md) | Separate installation window, retained session, library access and existing Windows-setup preservation |
| 2026-11-01 | [Mac native IPX investigation](investigations/native-ipx-mac-2026-11-01.md) | Final managed ROM2 discovery/joining confirmed in both directions; earlier gameplay confirmation, session-based permissions, adapter migration, profile/Undo behavior and VM NAT/bridge troubleshooting |
| 2026-11-01 | [LAN discovery investigation](investigations/lan-discovery-2026-11-01.md) | Battlefield/GameSpy query evidence and reusable diagnostic; LAN browsing restored after the tester disabled the Windows host’s virtual Ethernet adapter |
| 2026-11-01 | [Shared IPX and ROM2 investigation](investigations/ipx-rom2-networking-2026-11-01.md) | Optional shared IPX component, native engine/probe evidence, TCP/IP comparison, profile service parity and later multiplayer test |
| 2026-11-01 | [Installer destination mismatch](investigations/installer-destination-2026-11-01.md) | Why GOG setup bypassed the prepared external folder; shared Inno destination handoff and copy fallback |
| 2026-11-01 | [Graphics detection investigation](investigations/graphics-detection-2026-11-01.md) | Bootstrap launchers, delay imports, unknown API defaults, installed Rocket League regression and review-only migration |
| 2026-11-01 | [BF1942 Internet browser](investigations/bf1942-internet-browser-2026-11-01.md) | Verified obsolete master hostname, fingerprinted managed-copy correction, safe migration and combined Undo; user confirmed Internet servers appear after the two-slot correction |
| 2026-10-30 | [Wine 11 launcher surfaces](investigations/wine11-launcher-surfaces-2026-10-30.md) | Metal surface/presentation and foreign-child hosting fixes; Steam browser-only rendering policy, failed controls and verification limits |
| 2026-10-29 | [Resizable fullscreen-window feasibility](investigations/windowed-fullscreen-feasibility-2026-10-29.md) | Why Wine’s virtual desktop is disabled on the Mac driver, and the requirements for a shared scaling/input backend. Historical research; the driver backend was subsequently implemented |
| 2026-10-29 | [Chrono Trigger media investigation](investigations/chrono-trigger-media-2026-10-29.md) | Confirmed shared GStreamer library-path correction, startup evidence, migration and selected-game restart behavior |
| 2026-10-28 | [EA gameplay audio investigation](investigations/ea-gameplay-audio-2026-10-28.md) | The complete dated trial-and-error record for BC2/DAO audio, failed comparisons, restored settings, and remaining questions |

## Recording new findings

Update these documents in the same change as the implementation:

1. State the symptom, affected versions and hardware, and how it was reproduced.
2. Separate a confirmed cause from a hypothesis or a correlated log message.
3. Record the change that worked **and** unsuccessful comparisons worth avoiding.
4. Identify the scope: shared infrastructure, launcher-specific, game-specific, or one verified binary build.
5. Link the implementation and tests, and say what verification covered (startup, menus, gameplay, sound, input, restart or update recovery).
6. Describe fresh-install behaviour, migration, backup and Undo, and remaining limits.
7. Update the current status when new evidence supersedes a result; keep dated investigations as historical snapshots.

Keep credentials, account identifiers, personal names and paths, raw session logs, copyrighted game or runtime binaries, and machine-specific backups out of the repository. Use portable paths (`~/…`) and record checked hashes instead.
