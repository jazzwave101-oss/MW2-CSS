# Project roadmap

Status labels: **Planned** = agreed direction, not implemented; **In progress** = actively being developed; **Built** = code exists and compiles; **Live-tested** = verified in the target CS:S runtime.

## Current foundation

- [x] Import the v0.6.0 SourcePawn gameplay source and configuration.
- [x] Add a SourcePawn compile workflow pinned to SourceMod 1.13.0-git7481.
- [x] Build and upload a Windows x64 Monster extension-loader probe.
- [ ] Confirm the Monster probe loads in the actual 64-bit CS:S listen-server process.
- [ ] Port and validate the native NPC extension (x64-safe detours, pointer/RTTI handling, Windows x64 gamedata/signatures).

## Gameplay systems

### Weapon economy and native buy HUD — built, compile-verified

- [x] Restore the standard CS:S buy menu rather than blocking native buy commands.
- [x] Hook CS_OnGetWeaponPrice so CS:S uses the local dynamic price table.
- [x] Hook CS_OnBuyCommand to track/claim native bought weapon entities.
- [x] Support 27 CS:S firearms and grenade types.
- [x] Add separate pistol and non-pistol market pools inspired by Valve's 2006 Dynamic Weapon Pricing.
- [x] Recalculate from prior-round spend and adjust the next round's prices.
- [x] Add per-map opening price variation, floor/ceiling ratios and per-update change limits.
- [x] Persist server-local prices between maps.
- [ ] Confirm that prices display correctly in the native CS:S buy HUD and that money deductions match.
- [ ] Live-test weapon replacement, grenade purchases, ammo and dropped-weapon restrictions.
- [ ] Optional: build a central aggregation service for multiple participating servers; Valve's original global data feed is not available.

### Bot intelligence — built, compile-verified

- [x] Allow managed reinforcement bots to earn kill progression and call Conventional rewards.
- [x] Allow managed bots to choose Conventional or Support doctrine.
- [x] Give Support bots role-specific abilities and cooldowns.
- [x] Make reinforcement bots purchase their weapons through the market.
- [ ] Live-test bot target selection, affordability and crowded-server stability.

### Reinforcement insertion and lifetime — built, compile-verified

- [x] Preserve the agreed death rule: dying halves accumulated kill progress.
- [x] Set managed reinforcement lifetime to 180 seconds.
- [x] Let active squads survive round transitions.
- [x] Force newly joined reinforcement bots to spawn during an active round when enabled.
- [x] Add a duplicate-safe bot loadout queue.
- [ ] Live-test a clutch call-in, spawn placement, team balance, and expiry across round transitions.

### TF2 Level 3 sentry — built, compile-verified

- [x] Add a dedicated sentry controller separate from APC/field turret fire.
- [x] Add closest visible-enemy targeting and an idle ±50-degree scan.
- [x] Add smooth tracking, 16-damage minigun fire and guided rocket volleys.
- [x] Add configurable range, bullet/rocket damage, interval and rocket ammo.
- [x] Add a finite 200-shell pool and Engineer rearm action (+40 shells / +8 rockets for $300).
- [ ] Live-test aiming, world collision, rocket impacts, damage attribution and friendly-fire filtering.
- [ ] Add pose-parameter turret-head rotation and muzzle/rocket attachment support after TF2 model testing.
- [ ] Add construction/upgrade stages, authentic wrench animation/metal accounting and optional Wrangler/sapper behavior.

### TF2 Skeleton recreation — in progress (source audited; gameplay implementation planned)

- [x] Locate Valve's original TF2 Skeleton and sentry source in the public Source SDK 2013 repository.
- [x] Document Skeleton health, locomotion, target-selection, melee and mini-spawn behavior.
- [ ] Implement a CS:S native-bot Skeleton with TF2 model, melee-only combat and target reacquisition.
- [ ] Implement three Mini Skeletons on a normal Skeleton death.
- [ ] Add the Skeleton King as a separate boss variant after normal/minis are stable.
- [ ] Live-test the model, collision, navmesh movement, melee range and death/mini behavior.

### TF2 assets and visuals — planned

- [ ] Inspect local skeleton_sniper and buildables/sentry3 model/material files from the user's TF2 installation.
- [ ] Add optional asset download/precache manifest entries and CS:S-compatible fallbacks.
- [ ] Validate TF2 skins, attachments, pose parameters, materials and sounds in CS:S.
- [ ] Keep Valve binary assets out of the Git repository.

### Battlefield support systems

- [ ] Explore deployable defensive turrets, artillery, missile/air-defence systems, tanks and helicopters.
- [ ] Add counterplay: air-defence systems should intercept or disrupt hostile air support.
- [ ] Keep each system modular so maps without suitable assets/space remain playable.

## Native Monster extension milestones

- [x] Stage 1: compile a minimal Windows x64 SourceMod extension probe via GitHub Actions.
- [ ] Stage 2: confirm the probe loads in the actual CS:S process.
- [ ] Stage 3: port x64-safe detours and pointer handling.
- [ ] Stage 4: audit and implement Windows x64 gamedata/signatures.
- [ ] Stage 5: test one safe native NPC creation path before enabling waves or combat behavior.

## Release discipline

Compilation is not gameplay validation. A feature becomes Live-tested only after it has been exercised in the target CS:S listen server and its results have been recorded. Keep optional native code opt-in until ABI, gamedata and cleanup behavior are verified.
