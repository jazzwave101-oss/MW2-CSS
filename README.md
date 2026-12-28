# CS:S MW2 Killstreaks & Doctrines

A Counter-Strike: Source project bringing MW2-style killstreak rewards, role doctrines, reinforcements and battlefield support into a CS:S listen or dedicated server.

> **Current project status:** v0.6.0 is a source-only playtest refinement. Its SourcePawn source has passed static checks, but v0.6.0 has not been compiler-certified or live-tested. The native Monster extension below is a separate Windows x64 loader probe, not the NPC port.

## Project tracks

- **Gameplay plugin:** SourcePawn implementation of roles, Conventional/Support doctrines, killstreaks, bots, reinforcements, scripted vehicles and air attacks.
- **Native NPC extension:** staged Windows x64 port work based on `npcs-in-css`. The first milestone is only a safe SourceMod extension-loader probe.
- **Future systems:** TF2 asset/entity integration, demand-based weapon economy, bot-operated killstreaks/doctrines, and longer-lived battlefield reinforcements.

## Key documentation

- [Roadmap](ROADMAP.md)
- [Architecture and boundaries](docs/ARCHITECTURE.md)
- [Feature specifications](docs/FEATURE_SPECS.md)
- [NPC extension build and test plan](extensions/monster-probe/README.md)
- [Existing v0.6.0 playtest notes](docs/PLAYTEST_v0.6.0.md)

## Important compatibility notes

This is a **Counter-Strike: Source / Source 1** project. Counter-Strike 2 and Source 2 server plugins are not binary-compatible with it. TF2 assets or entity behavior must be legally sourced and technically adapted; TF2 entities cannot simply be dropped into CS:S.

No Valve-owned model, material, sound or map assets are redistributed here. Use content extracted from game installations you are licensed to use, and distribute it to players only where permitted.

## Development principles

1. Keep the SourcePawn gameplay plugin usable without the optional native NPC extension.
2. Keep the native extension disabled until it is built for the exact server architecture and passes a controlled load test.
3. Never ship an untested DLL as a release.
4. Keep implementation status explicit: **planned**, **in progress**, **built**, and **live-tested** are different states.
5. Preserve known-good snapshots and document changes in small, reviewable commits.

## First validation target

The initial GitHub Actions workflow builds a Windows AMD64 SourceMod extension probe and uploads the resulting `monster.ext.dll` as a workflow artifact. A successful build proves only that the extension compiles and is correctly marked AMD64; the DLL still needs a real CS:S runtime load test.
