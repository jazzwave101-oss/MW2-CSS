# Project roadmap

Status labels: **Planned** = agreed direction, not implemented; **In progress** = actively being developed; **Built** = code exists and compiles; **Live-tested** = verified in the target CS:S runtime.

## Current foundation

- [x] Import the v0.6.0 SourcePawn gameplay source and configuration into Git.
- [x] Add a SourcePawn compile workflow pinned to SourceMod 1.13.0-git7481.
- [x] Build and upload a Windows x64 Monster extension-loader probe.
- [ ] Confirm the Monster probe loads in the actual 64-bit CS:S listen-server process.
- [ ] Port and validate the native NPC extension (x64-safe detours, pointer/RTTI handling, Windows x64 gamedata/signatures).

## Gameplay systems

### Weapon economy — built, compile-verified

- [x] Remove free class primary/secondary weapons and role-granted grenades.
- [x] Require purchases for primary weapons, sidearms and grenades through `!buy`.
- [x] Add server-wide demand-based pricing.
- [x] Add 8% inflation per demand point, capped at +100%.
- [x] Decay demand by one point per weapon every 60 seconds.
- [x] Make unpurchased dropped weapon entities unavailable for pickup.
- [ ] Live-test market purchase, inventory replacement, death/respawn and bot buy behavior.

### Bot intelligence — built, compile-verified

- [x] Allow managed reinforcement bots to earn kill progression and call Conventional rewards.
- [x] Allow managed bots to select Conventional or Support doctrine.
- [x] Give Support bots role-specific abilities, nearest-enemy targeting for offensive rewards and cooldowns.
- [x] Make reinforcement bots purchase their own weapons through the market.
- [ ] Live-test bot target selection, ability cooldowns, market affordability and high-population stability.

### Kill progression and reinforcements — built, compile-verified

- [x] Preserve fractional kill progress; dying halves it rather than zeroing it.
- [x] Set managed reinforcement lifetimes to 180 seconds by default.
- [x] Let active reinforcements and pending deployments persist through ordinary round transitions.
- [x] Preserve map-end and plugin-unload cleanup.
- [ ] Live-test a squad that spans more than one round and confirm it expires at its original lifetime.

### TF2 content and entity behavior — planned / in progress

- [ ] Select and validate TF2 models/materials/sounds from local game content; do not commit Valve assets.
- [ ] Add tested optional model/material download manifests with CS:S-compatible fallbacks.
- [x] Add a SourcePawn Skeleton-inspired target-acquisition/steering adapter shared by APC and aircraft controllers.
- [x] Apply nearby-enemy pursuit to APC movement and smooth cluster reacquisition to bomber approach (compile-verified; live tuning still needed).
- [ ] Validate TF2 Skeleton models/animations as optional visual replacements; native TF2 entity registration/AI is not imported.
- [ ] Determine whether any specific behavior truly requires native C++ integration.

### Battlefield support systems

- [ ] Explore deployable defensive turrets, artillery, missile/air-defence systems, tanks and helicopters.
- [ ] Add counterplay: air-defence systems should be able to intercept or disrupt hostile air-support rewards.
- [ ] Keep each system modular so maps without suitable space or assets remain playable.

## Native Monster extension milestones

- [x] Stage 1: compile a minimal Windows x64 SourceMod extension probe via GitHub Actions.
- [ ] Stage 2: confirm the probe loads in the actual 64-bit CS:S process and check the SourceMod log.
- [ ] Stage 3: port x64-safe detours and pointer handling.
- [ ] Stage 4: audit and implement Windows x64 gamedata/signatures.
- [ ] Stage 5: test one safe native NPC creation path before enabling waves or combat behavior.

## Release discipline

Compilation is not gameplay validation. A feature becomes **Live-tested** only after it has been exercised in the target CS:S listen server and its results have been recorded. Keep optional native code opt-in until ABI, gamedata and cleanup behavior are verified.
