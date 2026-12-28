# Feature specifications and implementation status

Status labels: **Built** means code is present; **Compile-verified** means CI accepted the SourcePawn source; **Live-tested** means exercised in the target CS:S runtime. v0.7.3-dev1 passed CI run #39 with 0 errors and 229 warnings; v0.7.3-dev2 passed run #44 with 0 errors and 229 warnings; v0.7.3-dev3 passed run #47 with 0 errors and 231 warnings. Live testing remains pending.

## Native buy HUD and dynamic weapon economy

- Standard CS:S buy HUD is opened with `!buy` via the native `buymenu` command.
- `CS_OnGetWeaponPrice` overrides the native lookup; `CS_OnBuyCommand` tracks purchased entities.
- The catalogue includes 27 firearms and grenade types.
- Server-local pistol and non-pistol demand pools adjust prices using previous-round spend.
- Prices change at round start, receive small randomized map openings and persist between maps.
- A timed fallback supports roundless maps.
- HUD labels, account deductions, buy-zone/time behavior, entity claims and weapon replacement still need live verification.

## Team ammo support

- Engineer only: both doctrine variants of the `!ks` menu include team-wide reserve-ammo resupply.
- `!ks ammo` and the legacy `!ammo` command invoke the same action, with an Engineer-only role check in the command/helper path.
- Defaults: $350 paid once by the Engineer; reserve ammo is supplied to every living teammate on their team who has a purchased primary/sidearm.
- The action does not charge if no reserve ammo is supplied.
- Engineer Support tier 3 Portable Supply remains a distinct support ability.
- The team service still needs multi-player runtime testing.

## Scout War Machine

- Conventional Scout reward slot 3 arms five explosive shells.
- While armed, holding primary fire (M1) fires one shell per 0.65-second cooldown.
- The plugin suppresses ordinary primary weapon fire while the War Machine has shells remaining; normal fire returns when depleted.
- Need to live-test the attack input hook, shell count, cooldown, aim validation, projectile impact and death/respawn behavior.

## Unified killstreak / Support menu and loadout stripping

- `!ks` opens Conventional reward stock or Support perk tiers based on doctrine.
- `!perks` remains a backward-compatible alias.
- `!ks 1-4` selects a Conventional reward or Support tier.
- Engineer-only team-ammo resupply and Engineer dispenser deployment are additional menu actions, not numbered streak/perk tiers.
- `!help` first page lists useful commands and gameplay controls, not keyboard binds. `!kshelp` remains an alias to the same guide.
- Default primary weapons and grenades are stripped as soon as a role is detected, including while waiting for doctrine selection.
- The native CT USP / T Glock starter pistol is retained and remains usable without market ownership; buying a replacement sidearm removes it.
- Knife and objective C4 remain utility exceptions.
- Human role selection no longer grants an assault suit or CT defuse kit. Role selection controls abilities/doctrine, while firearms and grenades are obtained through the market. Managed reinforcement bots retain their separately market-purchased squad weapons.

## TF2 Level 3 sentry

- Dedicated controller with 216 HP, 1100-unit range, visible-enemy selection and idle sweep.
- 16-damage minigun at 0.10-second intervals; 200 shell capacity.
- 20 rockets with 100 damage / 180-unit blast radius and three-second launch cadence.
- Uses local `models/buildables/sentry3.mdl` if present; falls back to the HL2 floor turret otherwise.
- Controller sets `aim_pitch` / `aim_yaw` pose parameters and requests `idle_off`, `fire` and `fire_rocket` sequences when the TF2 model is active.
- Friendly bullet/knife hits service an allied Level 3 sentry: up to +40 shells, +8 rockets and +45 HP for $300, capped at 216 HP. This replaces `!sentryrearm`.
- Live tests still needed for CS:S model animation, prop damage hooks, aim, rocket impacts and friendly-hit detection.
- Actual TF2 muzzle attachment positions, wrench animation/metal accounting, Wrangler shield and sapper behavior remain future improvements.

## Engineer dispenser

- Engineer can deploy a local TF2 Level 3 dispenser model from the shared `!ks` menu or `!ks dispenser`.
- Defaults: $1,200 deploy price, 45-second personal cooldown, 300 HP, 320-unit radius and 180-second lifetime.
- Each service tick restores +8 HP, +4 armor and primary/sidearm reserve ammo to nearby living teammates.
- Live tests still needed for placement, model/material rendering, service radius, team filtering and destruction.

## Ordinary bot loadouts, kill progression and AI

- Ordinary CT/T `bot_quota` clients receive a mapped role from their current CS:S skin; a random team-valid fallback role is assigned if a bot model cannot be mapped.
- Bot starting cash is initialized only after `m_iAccount` exists. Their normal market purchase path has a tracked direct primary fallback so account timing/purchase failure cannot leave them with only a knife.
- Human and bot kills on any opposing player client, including ordinary fake-client bots, are eligible to award progression. Conventional players gain kill progress/reward stock; Support players gain War Credits. Team kills remain excluded.
- Ordinary bots now automatically use Conventional rewards / Support abilities once unlocked. They share the reward executor and nearest-enemy targeting logic used by managed reinforcements; the fourth reinforcement reward is intentionally excluded to prevent recursive bot spawning.
- `!mw2_botdiag` audits bot count, live bots, missing primary weapons, unmapped roles and missing doctrines. Per-bot role, doctrine, weapons, kills and reward stock are logged to the server console/log.
- Runtime verification is still required for every bot model, primary weapon selection, kill credit on normal bots, and automatic reward activation on both teams.

## Reinforcement insertion and lifetime

- Managed CS:S reinforcement bots last 180 seconds by default.
- Active squads and pending deployments survive ordinary round transitions.
- Newly called bots can be explicitly respawned during active rounds.
- Spawn loadout application is protected against duplicate manager/event calls.
- Live testing still needed for clutch insertions, team balance, spawn placement and expiry.

## TF2 Skeleton

Skeleton source was inspected, but playable Skeleton NPCs are deferred. Existing scripted APC, Helicopter and Gunship call-ins remain the vehicle-support path.

## TF2 assets and native entities

- The two supplied buildables RARs contain model/companion files and VMT definitions.
- The VTF images referenced by those VMT files are not included yet.
- CS:S does not automatically contain TF2's `obj_sentrygun` or `tf_zombie` server entity classes.
- The optional Monster extension remains independent and opt-in until its Windows x64 ABI, gamedata and detours are verified.

## Validation discipline

- v0.7.3-dev2 removes the unresolved CSTRIKE translated-alias native call and replaces it with local classname/legacy-alias lookup.

- v0.7.3-dev3 fixes ordinary bot market-account timing, gives bots a primary-weapon fallback, counts kills on normal fake-client opponents and runs automatic reward AI for normal quota bots.
A successful compile is not proof of correct gameplay. Do not label v0.7.3 live-tested until the native buy menu, team resupply, M1 War Machine, sentry service/animation and Engineer dispenser have been exercised in the Windows x64 CS:S listen server.
