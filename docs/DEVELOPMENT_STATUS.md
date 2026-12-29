# Development status — CS:S MW2 Doctrines

Last updated: 2026-12-29

## Gameplay plugin
- Current development branch: `feature/v0.7.5-vehicles-assets-agents-audio`.
- Current gameplay line: v0.7.6-dev9, including the compact Militia-van APC, scripted jump arc and Monster entity-factory diagnostics.
- Existing CS:S native-bot reinforcement path remains the default, independent of Monster.
- The optional real HL2 NPC path is present in SourcePawn but remains disabled by default. It checks and spawns `npc_antlionguard` and `npc_zombie` through `CreateEntityByName`, sets health / relationships, tracks EntRefs, and expires / cleans up spawned entities.
- The NPC path does not call a private Monster native. Monster registers native Source entity classnames; SourceMod's standard entity-factory calls are the intended bridge.
- SourcePawn NPC diagnostics now report whether each class factory can be instantiated and log the result.
- GitHub Actions run #110 compiled the dev9 SourcePawn source with SourceMod 1.13.0.7481: 0 errors, 252 warnings.

## Monster extension workstream
- Stage 1 Windows x64 loader probe source and workflow remain in `extensions/monster-probe`. That is only a loader/ABI test, not an NPC extension.
- A separate full-sized Windows x64 DLL candidate was inspected on 2026-12-29. Its PE architecture is AMD64, but its embedded build message explicitly says the port is compile-only pending validated CS:S x64 gamedata.
- The candidate ZIP contains only `monster.ext.dll`; it does not include source, gamedata, `monster_core.smx`, NPC scripts, downloads manifest, models, materials or sounds.
- The currently published upstream Monster gamedata uses `windows` and `linux` sections, with no `windows64` section. The upstream extension source selects only `windows` or `linux` signature keys. Those definitions must not be assumed correct for a 64-bit CS:S server.
- Do not load the candidate DLL on the user's primary listen server. It is not runtime-validated.
- See `MONSTER_EXTENSION_WIN64_STATUS.md` for findings, current integration contract and the required validation sequence.
- The dev9 SourcePawn compile is successful; no native Monster runtime or NPC AI test has been performed.

## Remaining Monster milestones
1. Obtain / retain the exact Windows x64 CS:S server binary and exact Monster candidate source/build provenance.
2. Produce architecture- and build-matched x64 gamedata for every required offset, signature and detour. Do not copy x86 Windows signatures into x64 entries.
3. Rebuild the native extension with that gamedata support, then validate extension load and all required engine hooks on an isolated backup server.
4. Install and verify the matching `monster_core.smx`, Monster downloads manifest, HL2 scripts, skill configuration and NPC model/material/sound assets.
5. Confirm `sm_mw2_npcdiag` reports both class factories available.
6. Test one Antlion Guard, then one zombie, checking spawn, AI, targeting/relationships, damage, health, expiry, cleanup, round transition and map transition.
7. Only after those tests pass, enable `sm_cssmw2_hl2npc_enabled 1` and consider additional NPC classes.

## Validation rules
- A PE32+ x64 DLL proves machine architecture only.
- A successful compile proves source/toolchain compilation only.
- A loader probe proves only the SourceMod extension load path.
- A successful extension load does not prove all engine signatures / detours work.
- A class factory probe proves class creation only; it does not prove AI, assets, hostility or lifecycle.
- Keep compile-verified, load-verified and live-game-tested results distinct.
