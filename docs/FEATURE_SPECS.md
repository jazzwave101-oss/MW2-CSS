# Feature specifications and implementation status

Status labels: **Built** means code is present and compiles; **Live-tested** means it has been exercised in the target CS:S server. The v0.7.2 command/help/loadout changes passed CI with 0 errors and 220 warnings; in-game verification is pending.

## Native buy HUD and dynamic weapon economy — built

- Standard CS:S buy menu is enabled.
- CS_OnGetWeaponPrice overrides the weapon price lookup; CS_OnBuyCommand tracks purchased entities.
- The catalogue includes 27 firearms and grenade types.
- Server-local pistol and non-pistol demand pools mimic the main behavior of Valve's retired Dynamic Weapon Pricing.
- Prices change at round start, use small randomized map openings and persist between maps.
- A timed fallback supports roundless maps.
- A true cross-server worldwide market needs an external aggregation service; Valve's original feed cannot be queried.
- Live testing still needed for HUD display, account deductions, buy-zone/time checks, ammo and entity claims.

## Bot killstreaks and doctrines — built

- Managed bots participate in kill progress, reward stock and Support War Credit logic.
- Bots choose Conventional or Support doctrine on initial deployment.
- Conventional bots use their highest available stocked reward from slots 1–3.
- Support bots use a role-specific ability when they reach tier 2, respecting cooldowns.
- Bots buy their reinforcement weapons through the market.
- Live testing still needed for target selection, affordability and behavior on crowded servers.

## Unified killstreak / Support menu and loadout stripping — implemented, validation pending

- `!ks` opens the relevant menu for the active doctrine: Conventional reward stock or Support perk tiers.
- `!perks` is retained as an alias to the same doctrine-aware menu.
- `!ks 1-4` selects a Conventional reward or a Support tier; active Support abilities require the player to be alive.
- `!help` now puts suggested client-console binds and the most-used commands on its first page, followed by the role reference pages.
- Default primary, sidearm and grenade slots are stripped as soon as a role is detected, including while the player is waiting to choose a doctrine. A live class/skin change also removes the old loadout. Standard knife and objective C4 remain utility exceptions.
- Suggested key bindings are examples displayed in help; the server does not silently modify a player's client config.

## Reinforcement insertion and lifetime — built

- Managed CS:S reinforcement bots last 180 seconds by default.
- Active squads and pending deployments survive ordinary round transitions.
- Newly called bots can be explicitly respawned during an active round.
- Spawn loadout application is protected against duplicate manager/event calls.
- Map end and plugin unload still clean up plugin-owned entities and bots.
- Live testing still needed for clutch insertions, team balance, spawn placement and expiry.

## TF2 Level 3 sentry — initial behavior port built

- Dedicated Level 3 controller separate from the field turret and APC.
- Nearest visible enemy targeting, idle ±50-degree sweep and smooth tracking.
- 16-damage minigun at 0.10-second interval.
- 200 shell capacity and 20 guided rockets, 100 damage, 180-unit blast radius, three-second cadence.
- 216 health and 1100-unit target range.
- Engineer-only !sentryrearm restores 40 shells and 8 rockets for $300 within 220 units.
- Current visual fallback is CS:S/HL2. Optional TF2 model path is available through the existing sentry model convar.
- Actual TF2 wrench animation/metal accounting, construction upgrades, pose-parameter turret-head rotation, muzzle attachments, Wrangler shield and sapper behavior remain future improvements.

## TF2 Skeleton — source audited, gameplay implementation deferred

The TF2 Skeleton server code was inspected for reference, but no Skeleton NPC implementation is planned in the current scope. Existing scripted APC, Helicopter and Gunship call-ins remain the route for vehicle-style battlefield support.

## TF2 assets and native entities — planned

- TF2 assets require companion files, materials, shaders and client download configuration; no Valve binaries are committed.
- CS:S does not automatically contain TF2's tf_zombie or obj_sentrygun server entity class.
- The Monster extension is an independent native workstream and remains opt-in until its Windows x64 ABI, gamedata and detours are verified.

## Validation discipline

A successful SourcePawn compile is not proof of correct gameplay. Treat the v0.7.1 development build as experimental until HUD pricing, purchases, bot respawns, sentry behavior and cross-round expiry are confirmed in the actual CS:S listen server.
