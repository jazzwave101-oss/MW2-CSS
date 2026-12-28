# Feature specifications and implementation status

Status labels: **Built** means code is present and compiles; **Live-tested** means it has been exercised in the target CS:S server. v0.7.0 is currently compile-verified but not live-gameplay-verified.

## Demand-based weapon economy — built

- Players purchase all primary weapons, sidearms and grenades through `!buy`.
- Standard CS:S buy commands and unpurchased pickup entities are blocked.
- Prices rise with global weapon demand and decay over time.
- Ammo resupply is available via `!ammo`.
- Knife, objective C4, armour and CT defuser remain free.
- Live testing still needed for inventory replacement, ammo limits and other plugins that may grant weapons.

## Bot killstreaks and doctrines — built

- Managed bots participate in kill progress, reward stock and Support War Credit logic.
- Bots choose Conventional or Support doctrine on initial deployment.
- Conventional bots use their highest available stocked reward from slots 1–3.
- Support bots use a role-specific ability when they reach tier 2, respecting the Support cooldown.
- Bots buy their reinforcement weapons from the market.
- Live testing still needed for target selection, affordability and behavior on crowded servers.

## Reinforcement lifetime — built

- Managed CS:S reinforcement bots last 180 seconds by default.
- Active squads and pending deployments survive ordinary round transitions.
- Expiry uses each bot's existing lifetime timestamp.
- Map end and plugin unload still clean up plugin-owned entities and bots.
- Live testing still needed across several round transitions and map changes.

## Death progression — built in the v0.6 baseline

- Death halves accumulated kill progress instead of resetting it to zero.
- Earned reward stock and War Credits are not removed by that half-progress penalty.
- Progress carries through ordinary round transitions.

## TF2 Skeleton-inspired vehicle behavior — initial adapter built

- The APC uses nearby-enemy reacquisition and short pursuit windows, returns to its saved destination after losing a target, and fires while moving.
- Bombers bias their approach toward enemy clusters near the selected strike point.
- This is a SourcePawn behavior recreation, not a native TF2 Skeleton entity import.
- Live tuning, optional model/animation import and further collision/path behavior remain future work.

## Native TF2 assets and entities — planned

The Source 1 CS:S game DLL does not contain TF2's native Skeleton class. TF2 model/material content must be validated locally and is not included in this repository. Deeper native behavior requires a separate Windows x64 extension/gamedata effort.

## Validation discipline

A successful SourcePawn compile is not proof of correct gameplay. Treat the v0.7.0 development build as experimental until market purchases, weapon pickup restrictions, bots, reinforcements and vehicle behavior are confirmed in the actual CS:S listen server.
