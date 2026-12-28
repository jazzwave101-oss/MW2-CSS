# Feature specifications and implementation status

Status labels: **Built** means code is present and compiles; **Live-tested** means it has been exercised in the target CS:S server. v0.7.1 is compile-verified but not yet live-gameplay-verified.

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

## TF2 Skeleton — source audited, gameplay implementation planned

Valve's public TF2 source has been inspected. Normal Skeleton: 50 HP, 300 run speed, 50 range/30 damage melee and 0.8–1.2 second attacks; Mini Skeleton: 0.5 scale, 40 range/20 damage; a normal Skeleton death spawns three minis. The source uses TF2 NextBot/nav mesh, so the first CS:S adaptation will use native CS:S bots for real navmesh movement and custom melee behavior.

## TF2 assets and native entities — planned

- TF2 assets require companion files, materials, shaders and client download configuration; no Valve binaries are committed.
- CS:S does not automatically contain TF2's tf_zombie or obj_sentrygun server entity class.
- The Monster extension is an independent native workstream and remains opt-in until its Windows x64 ABI, gamedata and detours are verified.

## Validation discipline

A successful SourcePawn compile is not proof of correct gameplay. Treat the v0.7.1 development build as experimental until HUD pricing, purchases, bot respawns, sentry behavior and cross-round expiry are confirmed in the actual CS:S listen server.
