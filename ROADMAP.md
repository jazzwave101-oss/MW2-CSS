# Project roadmap

Status labels: **Planned** = agreed direction, not implemented; **In progress** = actively being developed; **Built** = code exists; **Compile-verified** = CI accepted the source; **Live-tested** = verified in the target CS:S runtime.

## Current foundation

- [x] Import the v0.6.0 SourcePawn gameplay source and configuration.
- [x] Add a SourcePawn compile workflow pinned to SourceMod 1.13.0-git7481.
- [x] Build and upload a Windows x64 Monster extension-loader probe.
- [ ] Confirm the Monster probe loads in the actual 64-bit CS:S listen-server process.
- [ ] Port and validate the native NPC extension (x64-safe detours, pointer/RTTI handling, Windows x64 gamedata/signatures).

## Gameplay systems

### Native buy HUD and local weapon economy

- [x] Open the standard CS:S buy HUD through `!buy`; do not render a substitute shopping menu.
- [x] Override native weapon price lookups with `CS_OnGetWeaponPrice`.
- [x] Track native purchases with `CS_OnBuyCommand`.
- [x] Support 27 CS:S firearms and grenade types.
- [x] Adjust server-local prices from prior-round spend and persist them between maps.
- [ ] Live-test displayed prices, purchase money deduction, buy-zone/time rules, weapon replacement and dropped-weapon restrictions.

### Doctrine menus, shared team ammo and loadout rules

- [x] Make `!ks` doctrine-aware; keep `!perks` as an alias.
- [x] Add team-wide reserve-ammo resupply to both doctrine menus and keep `!ammo` as an alias.
- [x] Strip default primary, sidearm and grenade slots immediately after role detection.
- [x] Replace bind-heavy `!help` first page with gameplay commands.
- [ ] Live-test team ammo supply/charge and doctrine menu callbacks with multiple players.

### Scout War Machine

- [x] Arm five explosive shells with the Conventional Scout reward.
- [x] Use M1 / primary fire as the trigger with a 0.65-second cooldown.
- [x] Suppress ordinary primary weapon fire while War Machine ammo remains.
- [ ] Live-test input suppression, shot timing, projectile aim/impact, ammo depletion and normal gunfire restoration.

### Reinforcement insertion and lifetime

- [x] Preserve the agreed death rule: dying halves accumulated kill progress.
- [x] Set managed reinforcement lifetime to 180 seconds.
- [x] Let active squads survive round transitions.
- [x] Force newly joined reinforcement bots to spawn during an active round when enabled.
- [x] Add a duplicate-safe bot loadout queue.
- [ ] Live-test a clutch call-in, spawn placement, team balance, and expiry across round transitions.

### TF2 Level 3 sentry

- [x] Add a dedicated sentry controller separate from APC/field turret fire.
- [x] Add closest visible-enemy targeting, ±50-degree idle scan and smooth aim.
- [x] Add 16-damage minigun fire and guided rocket volleys.
- [x] Select the local TF2 `sentry3.mdl` when present and retain the HL2 floor-turret fallback.
- [x] Drive `aim_pitch` / `aim_yaw` pose parameters and request `idle_off`, `fire` and `fire_rocket` sequences.
- [x] Replace the `!sentryrearm` command with friendly bullet/knife hit service (ammo, rockets and health for $300).
- [ ] Live-test prop animation, melee hit detection, friendly service, aim, rocket impacts and destruction.

### Engineer dispenser

- [x] Add a deployable Level 3 dispenser option to both doctrine menus for Engineer.
- [x] Add local model selection, 300 HP, $1,200 cost, 45-second cooldown and 180-second lifetime.
- [x] Add nearby teammate health, armor and reserve-ammo service.
- [ ] Supply missing VTF textures and validate the dispenser model/materials in CS:S.
- [ ] Live-test placement, service radius, team filter, health and destruction.

### TF2 buildable assets

- [x] Inspect the user-supplied sentry/dispenser model archive and matching VMT definitions.
- [ ] Supply the VTF texture images referenced by the supplied materials.
- [ ] Validate TF2 skins, attachment origins, pose parameters, materials and animation behavior in CS:S.
- [ ] Keep Valve binary assets out of the Git repository.

### Vehicle-support systems

- [x] Keep scripted APC, Helicopter and Gunship call-ins as the current vehicle-support path.
- [ ] Optional: add further local-only model/material reskins after the sentry and dispenser visual pass.

### TF2 Skeleton recreation — deferred

- [x] Locate and inspect the original TF2 Skeleton source.
- [ ] Playable Skeleton NPCs are out of the current scope; the vehicle-support system does not need them.

## Native Monster extension milestones

- [x] Stage 1: compile a minimal Windows x64 SourceMod extension probe via GitHub Actions.
- [ ] Stage 2: confirm the probe loads in the actual CS:S process.
- [ ] Stage 3: port x64-safe detours and pointer handling.
- [ ] Stage 4: audit and implement Windows x64 gamedata/signatures.
- [ ] Stage 5: test one safe native NPC creation path before enabling waves or combat behavior.

## Release discipline

Compilation is not gameplay validation. A feature becomes Live-tested only after it has been exercised in the target CS:S listen server and its results have been recorded. Keep optional native code opt-in until ABI, gamedata and cleanup behavior are verified.
