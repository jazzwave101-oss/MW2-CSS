# Project roadmap

Status labels: **Planned** = agreed direction, not implemented; **In progress** = actively being developed; **Built** = code exists; **Live-tested** = verified in the target CS:S runtime.

## Current foundation

- [x] Create the GitHub project and document its tracks.
- [ ] Import the existing v0.6.0 SourcePawn source and configuration as a preserved baseline.
- [ ] Build the Monster Windows x64 loader probe in GitHub Actions.
- [ ] Load-test the probe in the user's 64-bit CS:S listen server.
- [ ] Audit the upstream NPC extension for x64 assumptions before porting engine hooks.

## Gameplay roadmap

### Weapon economy
- [ ] Remove default class/loadout weapons once the purchasing system is ready.
- [ ] Require every player weapon to be purchased through the in-game economy.
- [ ] Add demand-based weapon prices: prices increase as purchase volume rises.
- [ ] Define price floors, ceilings, decay/reset behavior, and team-wide versus server-wide demand before implementation.

### Bot intelligence
- [ ] Allow bots to earn and call killstreak rewards.
- [ ] Allow bots to choose and use Conventional or Support doctrines.
- [ ] Give bot decisions cooldowns, affordability checks and sensible target selection.

### Kill progression and reinforcements
- [ ] Keep the agreed death rule: dying halves the player's accumulated kill progress for the current round; do not erase it outright.
- [ ] Keep reinforcement squads alive for a three-minute lifetime.
- [ ] Let active reinforcement squads persist through round transitions; round-end cleanup must not delete them prematurely.
- [ ] Define how the three-minute lifetime interacts with map changes, disconnects, team swaps and server shutdown.

### TF2 content and entity behavior
- [ ] Investigate legally usable TF2 assets and adapt compatible models, materials, sounds and animations for CS:S.
- [ ] Evaluate which TF2 entity behaviors can be recreated with SourcePawn, and which require native C++ engine integration.
- [ ] Import or recreate the TF2 Skeleton entity behavior and adapt it to the APC and bomber gameplay entities.
- [ ] Preserve CS:S-compatible fallbacks when optional content is unavailable.

### Battlefield support systems
- [ ] Explore deployable defensive turrets, artillery, missile/air-defence systems, tanks and helicopters.
- [ ] Add counterplay: for example, air-defence systems can intercept or disrupt hostile air-support rewards.
- [ ] Keep each system modular so maps without suitable space or assets remain playable.

## Native Monster extension milestones

- [ ] Stage 1: build a minimal Windows x64 SourceMod extension.
- [ ] Stage 2: confirm the probe loads in the actual 64-bit CS:S process.
- [ ] Stage 3: port x64-safe detours and pointer handling.
- [ ] Stage 4: audit and implement Windows x64 gamedata/signatures.
- [ ] Stage 5: test one safe NPC creation path before enabling waves or combat behavior.

## Release discipline

No feature is considered complete because it appears in a roadmap or compiles. Record separate build and in-game test results. Keep experimental native code opt-in until it has passed controlled tests.
