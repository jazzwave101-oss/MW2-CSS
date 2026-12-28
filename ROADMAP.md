# Project roadmap

Status labels: **Planned** = agreed direction, not implemented; **In progress** = actively being developed; **Built** = code exists; **Compile-verified** = CI accepted the source; **Live-tested** = verified in the target CS:S runtime.

## Current foundation

- [x] Import the v0.6.0 SourcePawn gameplay source and configuration.
- [x] Add a SourcePawn compile workflow pinned to SourceMod 1.13.0-git7481.
- [x] Build and upload a Windows x64 Monster extension-loader probe.
- [ ] Confirm the Monster probe loads in the actual 64-bit CS:S listen-server process.
- [ ] Port and validate the native NPC extension (x64-safe detours, pointer/RTTI handling, Windows x64 gamedata/signatures).

## Gameplay systems

### Native CS:S weapons and economy boundary

- [x] Remove the custom dynamic weapon market, price hooks, purchase tracking, ownership claims and market persistence.
- [x] Stop assigning custom starting cash or kill cash; leave starting money to native `mp_startmoney`.
- [x] Restore native CS:S player spawn weapons, weapon pickups, full-slot replacement and buy-zone/buy-time behavior.
- [x] Remove class-specific primary/secondary weapon and grenade forcing from ordinary and reinforcement bots; rely on native CS:S bot selection.
- [ ] Live-test player loadouts, weapon pickup/swap, buy-menu behavior and native bot weapon variety.

### Doctrine menus, free team ammo and role abilities

- [x] Make `!ks` doctrine-aware; keep `!perks` as an alias.
- [x] Keep team-wide reserve ammo Engineer-only and make it free with a 60-second per-Engineer cooldown.
- [x] Make sentry servicing and Engineer dispenser deployment free while retaining their cooldowns and lifetime limits.
- [x] Remove custom market cash/price messaging and Sniper contract cash grants.
- [ ] Live-test team ammo resupply and cooldown with multiple players and bots.

### VSAT radar recon

- [x] Replace per-contact chat spam with the CS:S `CCSPlayerResource.m_bPlayerSpotted` table.
- [x] Hook `cs_player_manager` post-think and reveal enemy positions to the opposing side's native radar for 10 seconds.
- [x] Convert Sniper/Scout contact tags into timed radar spots.
- [ ] Live-test radar visibility, team filtering, expiry and ordinary radar spotting in the Windows x64 listen server.

### Rifle damage bonus

- [x] Replace the Support Sniper AWP-specific damage multiplier with an assault/automatic-rifle multiplier.
- [x] Exclude AWP and Scout to preserve their native damage profile.
- [ ] Live-test damage values with armor, hitgroups and different rifle classes.

### Kill progression and bot intelligence

- [x] Award Conventional progress and Support War Credits for enemy player deaths, including ordinary CS:S fake-client bots.
- [x] Run role-aware killstreak/support AI for ordinary quota bots and managed reinforcements.
- [x] Keep the fourth bot reward excluded to prevent recursive reinforcement spawning.
- [ ] Live-test kill event attribution, reward thresholds and bot ability activation on both teams.

### Scout War Machine

- [x] Arm five explosive shells with the Conventional Scout reward.
- [x] Use M1 / primary fire as the trigger with a 0.65-second cooldown.
- [x] Suppress ordinary primary weapon fire while War Machine ammo remains.
- [ ] Live-test input suppression, shot timing, projectile aim/impact, ammo depletion and normal gunfire restoration.

### Reinforcements, sentry and dispenser

- [x] Preserve the agreed death rule: dying halves accumulated kill progress.
- [x] Set managed reinforcement lifetime to 180 seconds and retain active squads across rounds.
- [x] Keep managed bot role/doctrine behavior and health scaling while leaving weapons to native CS:S bot AI.
- [x] Add a TF2 Level 3 sentry controller; friendly bullets/knife hits rearm and repair it for free.
- [x] Keep free Engineer dispenser deployment with a 45-second cooldown and 180-second lifetime.
- [ ] Live-test reinforcement weapons, sentry aim/repair, dispenser service and lifetime behavior.

### TF2 buildables assets and vehicle support

- [x] Inspect user-supplied sentry/dispenser model archive and matching VMT definitions.
- [ ] Supply the VTF texture images referenced by the supplied materials.
- [ ] Validate TF2 skins, attachments, pose parameters, materials and animation behavior in CS:S.
- [x] Keep scripted APC, Helicopter and Gunship call-ins as the current vehicle-support path.

### v0.7.5 vehicles, assets and agent handling

- [x] Separate the TF2 Level 3 sentry model path from the basic field turret model path.
- [x] Add `!mw2_assetdiag` to report local model-file presence and precache indices.
- [x] Disable native `mp_autoteambalance` / `mp_limitteams` while this plugin is active; restore the previous values on unload.
- [x] Turn Hunter-Killer into a visible managed projectile with impact-time damage and a scripted fallback when the missile model is unavailable.
- [x] Snap airstrike targets to ground and tighten the T Guerilla / Demoman Mixed Assault payload footprint.
- [x] Add CS:S stock helicopter and aircraft overhead ambience for their respective call-ins.
- [x] Search around team spawn for a roomier APC insertion point; increase the vehicle clearance hull, steer/jump sampling and lateral recovery attempts.
- [x] Queue alive player agent changes made through `joinclass` during buy time, applying the model on next spawn rather than forcing suicide.
- [x] Replace the recurring doctrine-selection popup with a one-time agent-change hint.
- [ ] Live-test TF2 sentry and basic turret spawn with local models/materials installed.
- [ ] Live-test Hunter-Killer collision/impact, Demolition Strike target accuracy and ambience.
- [ ] Live-test APC spawn scoring, collision size, movement, jumping and stuck recovery on Dust2/Italy and maps with tight corridors.
- [ ] Live-test joinclass index mapping, buy-time expiry, next-round model assignment and suicide blocking.
- [ ] Implement the separate Windows x64 native NextBot/navmesh path if true TF2 Skeleton-style APC locomotion is still required.

### TF2 Skeleton recreation — deferred

- [x] Locate and inspect original TF2 Skeleton source.
- [ ] Playable Skeleton NPCs are outside current scope; vehicle-support systems do not require them.

## Native Monster extension milestones

- [x] Stage 1: compile a minimal Windows x64 SourceMod extension probe via GitHub Actions.
- [ ] Stage 2: confirm the probe loads in the actual CS:S process.
- [ ] Stage 3: port x64-safe detours and pointer handling.
- [ ] Stage 4: audit and implement Windows x64 gamedata/signatures.
- [ ] Stage 5: test one safe native NPC creation path before enabling waves or combat behavior.

## Release discipline

Compilation is not gameplay validation. A feature becomes Live-tested only after it has been exercised in the target CS:S listen server and its results have been recorded.
