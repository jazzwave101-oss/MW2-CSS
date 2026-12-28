# CS:S MW2 Killstreaks & Doctrines

A Counter-Strike: Source (Source 1) gameplay project bringing MW2-style killstreaks, role doctrines, a demand-priced buy HUD, reinforcement squads and TF2-inspired battlefield assets into a CS:S listen or dedicated server.

## Current development state

The latest gameplay work is on branch feature/v0.7.2-doctrine-aware-ks-help-loadout, based on the v0.7.1 market/reinforcement/sentry pass.

**Latest build:** SourcePawn compiled successfully with SourceMod 1.13.0-git7481, matching the reported server compiler/runtime. The Level 3 sentry, HUD price integration and live-round reinforcement changes compile with 0 errors and 218 warnings. This is not yet live-gameplay-verified. See GitHub Actions for the compiler log and artifact.

## v0.7.1 changes (compile-verified)

- **Native CS:S buy HUD pricing:** normal CS:S buying is enabled; CS_OnGetWeaponPrice overrides the game's weapon price lookup and CS_OnBuyCommand tracks purchases.
- **Local Dynamic Weapon Pricing:** separate pistol and non-pistol markets learn from prior-round spend. Popular weapons rise, lower-demand alternatives fall; prices are persisted between maps.
- **Random match openings:** every map receives a small price variation, with floor/ceiling limits and smoothed demand response.
- **Live-round reinforcements:** newly-called bots are explicitly respawned during an active round when needed; duplicate-safe loadout queuing prevents double purchases.
- **TF2 Level 3 sentry combat:** 216 health, visible-enemy targeting, idle scanning, smooth tracking, 16-damage minigun fire, guided rockets, finite ammo and an Engineer rearm command.
- The TF2 visual model remains optional local content. The default CS:S/HL2 turret visual is retained as a fallback.

See docs/V0.7.1_GAMEPLAY.md, docs/USER_TESTING_AND_ASSETS.md and CHANGELOG_v0.7.1-dev.md.

## v0.7.2 development pass (CI pending)

- `!ks` is now doctrine-aware: Conventional opens killstreak rewards; Support opens perks. `!perks` remains an alias.
- `!ks 1-4` selects the current doctrine's reward/tier.
- `!help` starts with practical client-console keybind examples, then keeps the role reference pages.
- Default primary, sidearm and grenade loadouts are stripped as soon as a role is detected, even before doctrine selection. The standard knife and objective C4 remain utility exceptions.
- Skeleton NPCs are out of current scope. Existing scripted APC, Helicopter and Gunship call-ins stay in place as vehicle support.
- The TF2 Level 3 sentry controller still uses the fallback model until the user supplies the local TF2 sentry3 model and buildable materials.

The v0.7.2 SourcePawn compile passed in GitHub Actions run #27 with 0 errors and 220 warnings; listen-server gameplay verification is still pending. See CHANGELOG_v0.7.2-dev.md and docs/USER_TESTING_AND_ASSETS.md.

## Important distinction: local market versus worldwide demand

Valve's old CS:S global purchase feed is retired and cannot be queried by this plugin. v0.7.1 implements a server-local version of the same basic market behavior, persisted in addons/sourcemod/data/cssmw2_market.kv. A true multi-server community market would require a separate aggregation service and several participating servers. The local market works without any external service.

## TF2 source and assets

Valve's public Source SDK 2013 repository provides the TF2 sentry source reference. The project recreates sentry behavior in SourcePawn rather than importing TF2's entity class. The Level 3 sentry model/material binaries are not in this repository; see docs/TF2_ASSET_PORTING.md for the exact local asset request.

No Valve-owned model, material, sound, particle or map binaries are committed here.

## Project tracks

- **Gameplay plugin:** SourcePawn owns roles/doctrines, reward progression, weapon pricing, bot intelligence, reinforcements, scripted vehicles and the Level 3 sentry controller.
- **Native Monster extension:** separate optional C++ workstream. The current Windows x64 probe is only a loader/ABI test, not a completed NPC port.
- **Vehicle and sentry visuals:** optional local-only APC / Helicopter / Gunship reskins and TF2 Level 3 sentry model integration.
- **TF2 assets:** optional local-only model/material integration with CS:S-compatible fallbacks.

## Key documentation

- ROADMAP.md
- docs/ARCHITECTURE.md
- docs/FEATURE_SPECS.md
- docs/V0.7.1_GAMEPLAY.md
- CHANGELOG_v0.7.2-dev.md
- docs/TF2_ASSET_PORTING.md
- docs/USER_TESTING_AND_ASSETS.md
- docs/PLAYTEST_v0.6.0.md

## Compatibility boundaries

- This is a Counter-Strike: Source / Source 1 project. CS2 / Source 2 binaries are not directly compatible.
- A TF2 model does not import TF2's server-side entity class into CS:S.
- A SourcePawn prop/model is not automatically an NPC with native schedules or NextBot navigation.
- Do not commit Valve game assets or untested DLLs.
- A successful compile is not proof of correct gameplay. Mark features as compile-verified or live-tested accurately.

## Builds

The SourcePawn workflow downloads the matching SourceMod 1.13.0-git7481 compiler, compiles scripting/css_mw2_doctrines.sp and uploads css_mw2_doctrines.smx. The separate Monster workflow builds the Windows x64 extension probe. Workflow artifacts are retained for 30 days.
