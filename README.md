# CS:S MW2 Killstreaks & Doctrines

A Counter-Strike: Source (Source 1) gameplay project bringing MW2-style killstreaks, role doctrines, native CS:S weapon handling, reinforcement squads and TF2-inspired battlefield assets into a CS:S listen or dedicated server.

## Current development state

The active development branch is `feature/v0.7.5-vehicles-assets-agents-audio`; the current working source is v0.7.6-dev9. GitHub Actions run #110 compiled the dev9 SourcePawn source with SourceMod 1.13.0.7481: **0 errors, 252 warnings**. The changes are in draft PR #6; APC landing, bot loadout use, shield operation, new air-support behaviour and the optional Monster entity-factory path still require Windows x64 live testing.

## v0.7.4 native gameplay stability pass

- **Native player weapons:** role selection changes abilities/doctrine only. The plugin no longer strips primary weapons, sidearms or grenades, intercepts weapon pickups, or blocks full-slot weapon replacement.
- **Reinforcement equipment:** managed MW2 reinforcement bots now receive explicit role-specific weapon kits (M4A1, MP5, M3, AWP, M249, sidearms and grenades) and $16,000. The GIGN shield kit has a configurable classname via `sm_cssmw2_gign_shield_weapon`; `weapon_elite` is only a provisional assumption until the GameBanana archive is inspected. The external shield mod is not bundled.
- **Economy removal:** the plugin no longer assigns starting cash, awards kill cash, changes weapon prices, tracks purchases, persists market prices or maintains weapon-ownership claims. CS:S's own buying, cash and buy-zone rules remain in control. Native `mp_startmoney` determines starting money.
- **Engineer team ammunition:** Engineer-only whole-team reserve ammo is free and has a per-Engineer cooldown (60 seconds by default). `!ks ammo` and `!ammo` remain the entry points.
- **Free Engineer structures:** friendly sentry servicing and dispenser deployment no longer cost money; their existing service/deployment cooldowns remain.
- **VSAT contact markers:** team VSAT and individual recon marks now send a brief, team-only glow-sprite locator to enemy positions for 4 seconds. This is a first-person world-space marker approximation, not a true TF2 through-wall silhouette shader or a map/radar marker.
- **Rifle damage:** SAS Support marksman bonuses apply to assault rifles, automatic sniper rifles, AWP and Scout rifles.
- **Progression and bot AI:** kill progress, Support War Credits and automated bot reward use remain. Ordinary bots are still excluded from the fourth reinforcement reward to avoid recursive squad creation.

## v0.7.5 vehicle, asset, agent and sentry-stability pass

- **Sentry model paths:** TF2 Level 3 sentry uses `sm_cssmw2_model_sentry`; the basic field turret now has its own `sm_cssmw2_model_turret` path. `!mw2_assetdiag` reports each local model path and its precache index.
- **Hunter-Killer:** now launches an orange managed missile payload and applies damage at impact. A delayed visual-beam fallback keeps the strike functional if its missile model is missing.
- **Demolition Strike:** target coordinates are snapped to ground, and Mixed Assault rocket/grenade spread is reduced to keep its 18 payloads closer to the selected target.
- **APC insertion:** the APC is created 720 units above a clear spawn point and scripted down to the landing point before it starts moving. The visual now uses the stock CS:S Militia van (`models/props/cs_militia/van.mdl`) at 35% scale, roughly a large-crate-sized footprint, with a separate 44 × 28 × 36 navigation hull. When blocked by low cover, it performs a short animated jump arc (84 units high, 128 units forward) instead of instantly teleporting over the obstacle. Route navigation is still scripted SourcePawn steering, not TF2 native NextBot navigation; the new drop/hull behaviour requires live testing.
- **Team balance:** `sm_cssmw2_disable_engine_autobalance 1` disables `mp_autoteambalance` and `mp_limitteams` while the plugin is active, then restores their previous values when it unloads.
- **Agent selection:** living players can choose a different CS:S agent during buy time; the skin is queued for their next spawn/round. `kill` and `explode` are blocked during buy time, and the recurring doctrine popup is replaced by an agent-change hint.
- **Strike ambience:** helicopter call-ins use CS:S `ambient/overhead/hel1.wav` / `hel2.wav`; Gunship/plane call-ins use `plane1.wav`, `plane2.wav` or `plane3.wav`.
- **HL2 NPCs:** real HL2 NPC reinforcements remain disabled by default (`sm_cssmw2_hl2npc_enabled 0`). The plugin already uses Monster's native entity-factory contract (`CreateEntityByName` / `DispatchSpawn`) for `npc_antlionguard` and `npc_zombie`, but the newly built Windows x64 Monster DLL is explicitly compile-only and does not yet have validated CS:S x64 gamedata. Do not install it on the main listen server. See `docs/MONSTER_EXTENSION_WIN64_STATUS.md`.

## Preserved gameplay systems

- `!ks` opens Conventional killstreaks or Support perks; `!perks` remains an alias.
- Conventional kill progress, earned reward stock and unused War Machine shells now persist across deaths; Support War Credits also remain. Phoenix Tactical C4 Distribution gives connected living Terrorists a bomb immediately and connected dead Terrorists one on their next spawn in the same round. Team role mapping and doctrine abilities remain.
- Scout War Machine uses M1 to fire five explosive shells on a 0.65-second cooldown.
- The TF2-inspired Level 3 sentry controller, hit-based servicing, Engineer dispenser, APC, Helicopter and Gunship systems remain.
- Managed reinforcements keep their role visuals, 300 HP, doctrine selection and expiry behavior, with explicit loadouts. Alien Invasion creates four T-aligned CS:S bots (two SMG, two shotgun) dropped over the chosen area; they are not native HL2 Combine NPCs.

The normal CS:S `B` key continues to open the native buy menu according to the client's own key binding. This plugin does not rebind it or provide a custom `!buy` shop.

## TF2 assets

The latest all-in-one buildables archive included MDL companions, 60 VMT definitions and 79 VTF textures. Its corrected local package places the files under the expected `models/buildables/` and `materials/models/buildables/` paths. HL2 Dropship, Combine soldier and explosive-barrel assets are separate optional local assets and are not included in that TF2 buildables package. See `docs/TF2_ASSET_PORTING.md`.

No Valve-owned model, material, sound, particle or map binaries are committed here.

## Project tracks

- **Gameplay plugin:** SourcePawn owns roles/doctrines, reward progression, first-person team-only VSAT contact markers, bot intelligence, reinforcements, scripted vehicles, the Level 3 sentry and Engineer dispenser.
- **Native Monster extension:** separate optional C++ workstream. The Stage 1 DLL is only a loader probe; a separate full-sized Windows x64 candidate has been compiled but is explicitly compile-only, with no validated CS:S x64 gamedata or runtime test. It is not bundled or enabled.
- **Skeleton NPCs:** deferred; the current vehicle-support design does not need a separate Skeleton bot system.

## Key documentation

- `ROADMAP.md`
- `docs/ARCHITECTURE.md`
- `docs/FEATURE_SPECS.md`
- `docs/TF2_ASSET_PORTING.md`
- `docs/USER_TESTING_AND_ASSETS.md`
- `docs/MONSTER_EXTENSION_WIN64_STATUS.md`
- `CHANGELOG_v0.7.4-dev.md`
- `CHANGELOG_v0.7.5-dev.md`
- `CHANGELOG_v0.7.6-dev7.md`

## Compatibility boundaries

- This is Counter-Strike: Source / Source 1. CS2 / Source 2 binaries are not directly compatible.
- A TF2 model does not import TF2's server-side entity class into CS:S.
- A SourcePawn prop/model is not automatically an NPC with native schedules or NextBot navigation.
- Do not commit Valve game assets or untested DLLs.
- A successful compile is not proof of correct gameplay. Mark features as compile-verified or live-tested accurately.

## Builds

The SourcePawn workflow compiles `scripting/css_mw2_doctrines.sp` with SourceMod 1.13.0-git7481 and uploads `css_mw2_doctrines.smx`. The separate Monster workflow still builds only the Stage 1 Windows x64 loader probe; the full Monster candidate is not built by that workflow.
