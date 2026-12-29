# v0.7.6-dev10 — Monster entity-factory integration preparation

## SourcePawn integration
- Clarified that the optional HL2 NPC integration uses Monster's native Source entity class registration through SourceMod's standard `CreateEntityByName` / `DispatchSpawn` path. It does not require a private Monster SourcePawn native.
- Updated CVar, startup and player-facing diagnostics so the dependency is no longer described as Linux-only.
- Improved `sm_mw2_npcdiag` to log whether `npc_antlionguard` and `npc_zombie` can be instantiated by the current game / extension entity factory.
- Kept `sm_cssmw2_hl2npc_enabled` disabled by default. The existing Antlion Guard and 15-zombie call-ins remain unavailable unless the classes can be instantiated and their assets / runtime behavior have been verified.

## Native extension findings
- Inspected `monster-ext-win64-compile-only.zip`: its DLL is AMD64 PE32+, but includes an explicit message that the port is compile-only pending validated CS:S x64 gamedata.
- The archive contains only the DLL, not the matching gamedata, Monster Core plugin, assets or source used to build it.
- The upstream published Monster gamedata contains `windows` and `linux` entries, but no `windows64` section; the upstream extension source selects only `windows` or `linux` signatures.
- The candidate is not installed, bundled or enabled. Do not load it on the primary listen server.

## Documentation
- Added `docs/MONSTER_EXTENSION_WIN64_STATUS.md` with the integration contract, candidate limitations, required dependency set and staged validation plan.
- Updated README, development status and the Windows x64 playtest plan.

## Validation
- GitHub Actions run #110 compiled the dev9 SourcePawn source with SourceMod 1.13.0.7481: 0 errors, 252 warnings.
- No Monster extension runtime test has been performed. The candidate DLL remains compile-only and is not included in the install package.


## v0.7.6-dev10 — SourceMod 1.13.0-git7527 compatibility rebuild

- Recompiled the CS:S Doctrines plugin using the SourceMod 1.13.0-git7527 compiler to match the user's installed SourceMod 1.13.0.7527 / SourcePawn 2.0 runtime.
- Split the model-precache summary across two LogMessage calls to avoid exceeding the SourcePawn variadic native argument limit (the server previously reported parameter 10 / total 9).
- No gameplay balance or killstreak behavior was intentionally changed.
- Runtime loading and gameplay still require confirmation in the user's CS:S listen server.
