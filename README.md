# CS:S MW2 Killstreaks & Doctrines

A Counter-Strike: Source (Source 1) gameplay project bringing MW2-style killstreaks, role doctrines, native CS:S weapon handling, reinforcement squads and TF2-inspired battlefield assets into a CS:S listen or dedicated server.

## Current development state

The active development branch is `feature/v0.7.4-native-weapons-vsat-no-economy`. It is a stability pass built on v0.7.3-dev3. SourcePawn CI run #52324031315 compiled it with SourceMod 1.13.0-git7481: **0 errors, 208 warnings**. It remains experimental until tested in the Windows x64 CS:S listen server.

## v0.7.4 native gameplay stability pass

- **Native player weapons:** role selection changes abilities/doctrine only. The plugin no longer strips primary weapons, sidearms or grenades, intercepts weapon pickups, or blocks full-slot weapon replacement.
- **Native bot weapons:** ordinary quota bots and managed MW2 reinforcement bots keep the weapons selected by native CS:S bot AI. No class-specific M4A1, MP5, AWP or other firearm is forced by the plugin.
- **Economy removal:** the plugin no longer assigns starting cash, awards kill cash, changes weapon prices, tracks purchases, persists market prices or maintains weapon-ownership claims. CS:S's own buying, cash and buy-zone rules remain in control. Native `mp_startmoney` determines starting money.
- **Engineer team ammunition:** Engineer-only whole-team reserve ammo is free and has a per-Engineer cooldown (60 seconds by default). `!ks ammo` and `!ammo` remain the entry points.
- **Free Engineer structures:** friendly sentry servicing and dispenser deployment no longer cost money; their existing service/deployment cooldowns remain.
- **Orbital VSAT:** recon sweeps and sniper/scout spot effects write to CS:S's `CCSPlayerResource.m_bPlayerSpotted` table through `cs_player_manager`. Enemy positions are revealed on the native radar for 10 seconds instead of being printed as names and distances in chat. Runtime radar visibility still needs validation.
- **Rifle damage:** the Support Sniper damage bonus now applies to assault rifles and automatic sniper rifles; the AWP and Scout are excluded.
- **Progression and bot AI:** kill progress, Support War Credits and automated bot reward use remain. Ordinary bots are still excluded from the fourth reinforcement reward to avoid recursive squad creation.

## Preserved gameplay systems

- `!ks` opens Conventional killstreaks or Support perks; `!perks` remains an alias.
- Conventional kill progress and reward stock, Support War Credits, team role mapping and doctrine abilities remain.
- Scout War Machine uses M1 to fire five explosive shells on a 0.65-second cooldown.
- The TF2-inspired Level 3 sentry controller, hit-based servicing, Engineer dispenser, APC, Helicopter and Gunship systems remain.
- Managed reinforcements keep their role visuals, 300 HP, doctrine selection and expiry behavior, but do not receive forced firearms or grenade loadouts.

The normal CS:S `B` key continues to open the native buy menu according to the client's own key binding. This plugin does not rebind it or provide a custom `!buy` shop.

## TF2 assets

The supplied buildables archives contain the TF2 sentry/dispenser model files and VMT definitions, but not the referenced VTF textures. The model appearance therefore still needs the texture tree from the local TF2 installation. See `docs/TF2_ASSET_PORTING.md` for outstanding texture paths.

No Valve-owned model, material, sound, particle or map binaries are committed here.

## Project tracks

- **Gameplay plugin:** SourcePawn owns roles/doctrines, reward progression, native-radar VSAT, bot intelligence, reinforcements, scripted vehicles, the Level 3 sentry and Engineer dispenser.
- **Native Monster extension:** separate optional C++ workstream. The Windows x64 probe is only a loader/ABI test, not a completed NPC port.
- **Skeleton NPCs:** deferred; the current vehicle-support design does not need a separate Skeleton bot system.

## Key documentation

- `ROADMAP.md`
- `docs/ARCHITECTURE.md`
- `docs/FEATURE_SPECS.md`
- `docs/TF2_ASSET_PORTING.md`
- `docs/USER_TESTING_AND_ASSETS.md`
- `CHANGELOG_v0.7.4-dev.md`

## Compatibility boundaries

- This is Counter-Strike: Source / Source 1. CS2 / Source 2 binaries are not directly compatible.
- A TF2 model does not import TF2's server-side entity class into CS:S.
- A SourcePawn prop/model is not automatically an NPC with native schedules or NextBot navigation.
- Do not commit Valve game assets or untested DLLs.
- A successful compile is not proof of correct gameplay. Mark features as compile-verified or live-tested accurately.

## Builds

The SourcePawn workflow compiles `scripting/css_mw2_doctrines.sp` with SourceMod 1.13.0-git7481 and uploads `css_mw2_doctrines.smx`. The separate Monster workflow builds the Windows x64 extension probe.
