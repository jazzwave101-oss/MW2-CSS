# CS:S MW2 Killstreaks & Doctrines

A Counter-Strike: Source (Source 1) gameplay project bringing MW2-style killstreaks, role doctrines, a native dynamic-price buy HUD, reinforcement squads and TF2-inspired battlefield assets into a CS:S listen or dedicated server.

## Current development state

The current development branch is `feature/v0.7.3-native-buy-team-ammo-engineer-tools`, built on the v0.7.2 doctrine-aware command/menu changes. It remains experimental until tested in the Windows x64 CS:S listen server.

## v0.7.3 development pass

- **Native buy HUD:** `!buy` opens the game's own `buymenu`; this project changes the weapon price lookup instead of drawing a substitute shop.
- **Engineer team ammo:** Engineers alone see the $350 whole-team reserve-ammo resupply option in either doctrine. `!ks ammo` and `!ammo` are Engineer-only entry points.
- **Scout War Machine:** after the Conventional Scout unlocks it, holding primary fire (M1) launches its five explosive shells on a 0.65-second cooldown. Normal primary fire is suppressed while the War Machine is armed.
- **TF2 Level 3 sentry:** the controller now selects the TF2 `sentry3.mdl` when present, drives its `aim_pitch` / `aim_yaw` pose parameters and requests its `idle_off`, `fire` and `fire_rocket` sequences. If the model is absent it falls back to the HL2 floor turret.
- **Hit-based sentry service:** friendly bullets or knife hits repair the sentry and replenish shells/rockets; one service action costs $300.
- **Engineer dispenser:** the Engineer can deploy a TF2 Level 3 dispenser from the shared `!ks` menu. It heals, restores armor and supplies reserve ammo to nearby teammates.
- **No keybind setup:** `!help` now lists the actual in-game controls and menu actions. It no longer recommends F-key or mouse-side-button binds.

The v0.7.3-dev2 SourcePawn changes remove the plugin's calls to the unresolved CSTRIKE translated-alias native, preserve the team starter pistol, remove free role-spawn armor/defuser grants, and restrict paid team ammo to Engineers. The v0.7.3-dev3 follow-up fixes bot loadout initialization, counts kills against ordinary CS:S bots, and gives ordinary quota bots their own reward AI. GitHub Actions run #47 compiled dev3 with SourceMod 1.13.0-git7481: 0 errors, 231 warnings. Live listen-server verification is still pending. See `CHANGELOG_v0.7.3-dev.md` and `docs/USER_TESTING_AND_ASSETS.md`.

## v0.7.3-dev3 bot AI and progression

- Ordinary `bot_quota` bots and managed MW2 reinforcements both earn Conventional reward stock / Support War Credits from enemy kills.
- Human kills on ordinary bots now count toward human progression; normal bots also receive kill progress when they defeat enemies.
- Ordinary bots use the same role-aware automatic killstreak/support action logic as managed reinforcements. They do not call the fourth reinforcement reward, avoiding recursive bot spawning.
- Market initialization waits until CS:S creates `m_iAccount`; bot loadout code has a tracked primary-weapon fallback and assigns a fallback team role if a bot skin cannot be mapped.
- `!mw2_botdiag` now audits alive bots, primary-weapon presence, mapped roles and doctrine state, with per-bot details in the server console/log.

## v0.7.2 foundation

- `!ks` is doctrine-aware: Conventional opens killstreaks; Support opens perks. `!perks` remains an alias.
- `!ks 1-4` selects the active doctrine's reward/tier.
- Default primary weapons and grenades are removed once a role is detected, including before doctrine selection. The native CT USP / T Glock starter pistol, knife and objective C4 remain. Role selection no longer grants an assault suit or CT defuse kit.
- The help guide retains its role-reference pages.

The v0.7.2 SourcePawn compile passed in GitHub Actions run #27 with 0 errors and 220 warnings.

## Native buy HUD and local market

CS:S uses the native buy menu and its ordinary buy-zone / buy-time restrictions. The plugin overrides prices through `CS_OnGetWeaponPrice`, tracks native purchases with `CS_OnBuyCommand`, and adjusts prices using this server's previous-round demand. Prices persist locally in `addons/sourcemod/data/cssmw2_market.kv`. The implementation does not require a worldwide market service.

## TF2 assets

The user-supplied buildables archives contain the TF2 sentry/dispenser model files and VMT material definitions. The VTF texture images are not present in those two archives, so the models still need their referenced textures before their appearance can be considered complete. `addons/sourcemod/configs/css_mw2_model_downloads.txt` lists the supplied 60 VMT definitions and 73 referenced VTF paths; missing textures are counted in the startup log. See `docs/TF2_ASSET_PORTING.md` for the outstanding texture list.

No Valve-owned model, material, sound, particle or map binaries are committed here.

## Project tracks

- **Gameplay plugin:** SourcePawn owns roles/doctrines, reward progression, weapon pricing, bot intelligence, reinforcements, scripted vehicles, the Level 3 sentry and Engineer dispenser.
- **Native Monster extension:** separate optional C++ workstream. The Windows x64 probe is only a loader/ABI test, not a completed NPC port.
- **Vehicle and building visuals:** optional local-only APC / Helicopter / Gunship reskins and TF2 buildable model integration.
- **Skeleton NPCs:** deferred; the current vehicle-support design does not need a separate Skeleton bot system.

## Key documentation

- `ROADMAP.md`
- `docs/ARCHITECTURE.md`
- `docs/FEATURE_SPECS.md`
- `docs/V0.7.1_GAMEPLAY.md`
- `CHANGELOG_v0.7.2-dev.md`
- `CHANGELOG_v0.7.3-dev.md`
- `docs/TF2_ASSET_PORTING.md`
- `docs/USER_TESTING_AND_ASSETS.md`
- `docs/PLAYTEST_v0.6.0.md`

## Compatibility boundaries

- This is a Counter-Strike: Source / Source 1 project. CS2 / Source 2 binaries are not directly compatible.
- A TF2 model does not import TF2's server-side entity class into CS:S.
- A SourcePawn prop/model is not automatically an NPC with native schedules or NextBot navigation.
- Do not commit Valve game assets or untested DLLs.
- A successful compile is not proof of correct gameplay. Mark features as compile-verified or live-tested accurately.

## Builds

The SourcePawn workflow downloads the matching SourceMod 1.13.0-git7481 compiler, compiles `scripting/css_mw2_doctrines.sp` and uploads `css_mw2_doctrines.smx`. The separate Monster workflow builds the Windows x64 extension probe. Workflow artifacts are retained for 30 days.
