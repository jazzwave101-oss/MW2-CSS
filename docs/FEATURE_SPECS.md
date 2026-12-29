# Feature specifications — v0.7.4 development

## Native CS:S weapons and economy boundary

- Role and doctrine selection changes abilities and progression only; it no longer removes or grants player firearms, sidearms, grenades, armor or defuse kits.
- The plugin does not install a weapon-ownership hook, block dropped-weapon pickup, intercept buy commands, override native prices, assign starting cash or reward kill cash.
- CS:S controls player starting equipment, weapon pickup/replacement, weapon selection, buying restrictions and money through its native systems, including `mp_startmoney`.
- Ordinary quota bots and managed reinforcement bots keep firearms selected by native CS:S bot AI. Role identity still controls their MW2 abilities, Support logic, skins and reinforcement health.
- The plugin no longer imposes class firearm lists such as M4A1, MP5 or AWP on bots.

## Doctrine menus and free Engineer team ammunition

- `!ks` opens Conventional or Support menu based on doctrine; `!perks` remains an alias.
- Engineer-only team ammo resupply is available from either `!ks` menu and via `!ks ammo` / `!ammo`.
- The resupply is free and supplies reserve ammo to living teammates who have a primary and/or sidearm. It starts a 60-second per-Engineer cooldown only when ammo is actually supplied.
- Engineer Support Portable Supply remains a separate Support ability.

## Sentry and dispenser service

- Friendly bullets/knife hits service a Level 3 sentry: replenish reserve shells/rockets and restore health. It is free; the existing per-entity service throttle remains.
- Engineer dispenser deployment is free. The one-dispenser-per-owner rule, 45-second cooldown, 300 HP and 180-second lifetime remain.
- The dispenser continues to heal, restore armor and supply reserve ammo to nearby living teammates.

## Orbital VSAT radar recon

- Recon sweep rewards activate a team-wide 10-second radar reveal.
- The plugin finds the CS:S `CCSPlayerResource.m_bPlayerSpotted` send-property offset and hooks the `cs_player_manager` entity with `SDKHook_ThinkPost`.
- During an active VSAT window, enemy player indices are marked in the native spotted-player table; CS:S renders the contacts through its existing radar system.
- Sniper/Scout hit tags create a timed individual radar spot rather than printing each contact's name and distance to chat.
- The radar property is a per-target spotted flag. The team-scoped timer marks only opposing players; each team already sees its own players on the native radar. Live verification is still required for the specific CS:S x64 build.

## Kill progression and bot AI

- Enemy `player_death` events award Conventional kill progress or Support War Credits to the attacker, including ordinary CS:S bots.
- Conventional progress carries across rounds and lives, but resets to zero once all four configured reward thresholds have been reached. This starts a new repeatable killstreak cycle while preserving all earned reward stock. On death, only half of the current-life kills in the active cycle are removed; kills from a completed cycle are no longer subject to the death penalty. Support War Credits and unused War Machine shells remain unchanged. Reward stock remains capped at 3 per reward.
- Ordinary quota bots and managed reinforcements use role-aware automatic reward/Support logic. The fourth Conventional reward remains excluded from bot AI to avoid recursive reinforcement waves.
- `!mw2_botdiag` remains available for alive-bot, primary-weapon, role and doctrine diagnostics.

## Managed-asset combat and bot anti-asset fire

- The SAS Support Helicopter loiters over its marked area, strafes up to four visible enemy players per pass, and drops a scripted HE grenade toward a nearby enemy cluster every 5–7 seconds when a valid cluster is found.
- The helicopter can also fire on a visible hostile managed asset when no enemy infantry are exposed in its current strafe pass.
- APC turrets and managed sentries can acquire visible hostile managed assets as targets in addition to enemy players.
- Ordinary CS:S bots and MW2 reinforcement bots receive a team-aware scripted anti-asset firing pass. When no exposed enemy player is within 720 units, an armed bot can fire at the nearest visible hostile APC, sentry, dispenser, aircraft/bomber, rocket or grenade within 2,400 units. The pass applies bullet damage attributed to the bot and draws a team-colored tracer.
- This is a SourcePawn combat simulation layered over stock CS:S bots. It does not modify Valve's native bot enemy-selection list, make bots pathfind toward props, or force their normal AI to abandon a nearby player fight. Team checks prevent bots from shooting friendly managed assets.
- This behavior is compile-verified; live gameplay, aircraft targeting, grenade drops and bot anti-asset balance still require in-game testing.

## Support Sniper rifle damage

- The Support Sniper damage multiplier applies to assault rifles and automatic sniper rifles: M4A1, AK-47, AUG, SG552, FAMAS, Galil, G3SG1 and SG550.
- AWP and Scout are excluded. Existing multipliers remain 1.18x and 1.30x at the earned Support tiers.
- Support Sniper Recon Tagging (tier 3) marks an enemy for 10 seconds after a damaging hit with any weapon.
- Other generic temporary damage effects (for example Combat Stim) remain independent.

## Preserved features

- Conventional role-specific killstreaks and Support ability trees.
- Scout M1 War Machine, APC/aircraft/managed payloads, sentry and dispenser controller.
- Native CS:S bot spawning and reinforcement lifetime management.
- TF2 model/material manifests; local Valve assets are not committed to the repository.

## Validation status

v0.7.4-dev1 is **compile-verified** by GitHub Actions run #52324031315 using SourceMod 1.13.0-git7481: 0 errors, 208 warnings. It is not live-game-tested yet. Remaining validation: native player weapon behavior; dropped pickup with full inventory; native bot weapon variety; unchanged money behavior; player/bot kill progression; bot reward use; radar visibility/expiry; free Engineer supply/services; Support Sniper rifle damage.

 
## v0.7.5 sentry and field turret model layout

- TF2 Level 3 sentry uses `sm_cssmw2_model_sentry`, default `models/buildables/sentry3.mdl`.
- Assets may be installed in the usual `cstrike/models/` and `cstrike/materials/` trees, or placed under `cstrike/custom/mw2_tf2_assets/` while preserving the same relative `models/` and `materials/` paths. Include all `.mdl` companions and referenced `.vmt`/`.vtf` files.
- The basic field turret uses the separate `sm_cssmw2_model_turret`, default `models/combine_turrets/floor_turret.mdl`.
- Run `!mw2_assetdiag` in-game to show each configured model's file presence and precache index.
- Model files and companions must be placed beneath the CS:S mod folder, normally `cstrike/models/`; materials go beneath `cstrike/materials/`.
- The supplied TF2 buildables archives contained sentry/dispenser model companions and VMTs but did not contain the referenced VTF textures. The models may render with missing textures until the matching VTFs are installed.

## v0.7.5 Hunter-Killer and Demolition Strike

- Hunter-Killer now creates an orange `Asset_Rocket` managed payload, targeted at the player's crosshair enemy or ground point. Damage is applied by the shared payload impact path; the model is not supposed to apply instant damage on launch.
- If the configured missile model is unavailable, the code draws an orange tracer and schedules a delayed impact. A stock CS:S grenade model is attempted as a visual fallback.
- Demolition Strike ground-snaps its selected point and uses a narrower Mixed Assault payload footprint. The exact area and impact behavior require live tests.

## v0.7.5-dev2 convoy and combat tuning

- APC convoy defaults: 10,000 HP and 3,000-unit turret acquisition/pursuit range. Target scanning is more frequent, the initial firing delay is 0.08 seconds, and the firing cadence is 0.12 seconds.
- Heavy Conventional Suppressive Barrage is a smoke-and-flash carpet, not an HE payload strike. It places 24 smoke temp-entity puffs and flashes opposing players in the strike area; it causes no explosive damage.
- Heavy Armor Cache affects every connected teammate, including the caller, regardless of distance. Each recipient gets full armor, up to +20 HP while alive, and 25% less incoming damage until their next death.
- Fat Scout Heavy Armor (Support Heavy tier 3) sets the player to 150 HP and full armor. A TraceAttack hook scales head hits before CS:S hitgroup processing, removing the headshot multiplier.
- Fat Scout explosive rounds (Support Heavy tier 2+) proc from all firearms, not only M3/XM1014; knives, grenades and C4 are excluded.

## v0.7.5 APC movement boundaries

- APC deployment samples candidate positions in rings around the summoning team's spawn, checks floor and full-chassis clearance, then chooses the candidate with the most clear escape directions.
- Movement traces use an approximate chassis hull, test more steering angles and jump heights, and try lateral recovery when stuck.
- APCs remain `prop_dynamic_override`-based SourcePawn-controlled assets. This does not port TF2's native Skeleton NPC / NextBot locomotion or navmesh path-following.
- v0.7.6-dev14: after nine seconds of failed movement and lateral recovery, an APC permanently latches into a stationary guard state at its last reachable position. Enemy scanning can no longer retarget it and restart the blocked route; its turret remains able to engage targets. The fallback warning is therefore emitted once per APC instead of every movement tick.

## v0.7.5 team balance, agent selection and ambience

- With `sm_cssmw2_disable_engine_autobalance 1`, `mp_autoteambalance` and `mp_limitteams` are set to zero after config execution. Their previous values are restored on plugin unload.
- An alive player can select a different `joinclass` agent during `mp_buytime`; the selected model is queued and applied on the next spawn. Live class selection does not kill or respawn the player.
- `kill` and `explode` console commands are blocked for alive players during buy time.
- A one-time agent-change hint replaces the recurring doctrine popup. Role changes still prompt the player to choose a doctrine when needed.
- Helicopter call-ins use the CS:S overhead helicopter sounds; Gunship/plane call-ins use the CS:S overhead plane sounds.

## v0.7.5-dev3 air call-ins and ambience diagnostics

- The asset diagnostic now reports both aircraft model paths/precache indices and all five stock CS:S overhead sound files.
- Helicopter and plane/jet flyby samples are broadcast with no distance attenuation, avoiding the normal 3D sound falloff from a far-away bombsite.
- The TF2 buildables archive does not contain the Combine Helicopter or Gunship models; those require separate HL2-compatible model assets. Without a precached aircraft model, scripted payload effects still run, but the visible aircraft prop is skipped.
- The supplied TF2 archive has a redundant top-level folder and flattened models/materials paths; it contains no VTF texture files. Use the corrected asset-layout ZIP, then add the matching VTFs from the original asset source.

## v0.7.5 HL2 NPC boundary

- `sm_cssmw2_hl2npc_enabled` remains `0` by default and in the supplied config. CS:S does not ship HL2 NPC AI; the optional NPCs-in-CS:S extension supplies the entity classes and engine integration.
- The extension maintainer's September 25, 2024 update states that the current release supports Linux only. The Windows x64 listen-server branch therefore cannot enable real HL2 NPC reinforcements by changing the cvar alone. A Windows port of the native extension and its gamedata would be required.
- On a compatible Linux server with the extension, its gamedata and `monster_core.smx` installed and successfully loaded, set `sm_cssmw2_hl2npc_enabled 1`. The Doctrines plugin then probes for `npc_antlionguard` / `npc_zombie` before consuming a reward.
