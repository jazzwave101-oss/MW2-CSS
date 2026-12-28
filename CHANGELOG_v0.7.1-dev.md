# v0.7.1 development changelog

## Buy HUD and weapon market

- Re-enabled the native CS:S buy menu; standard buy and weapon purchases are no longer blocked.
- Added CS_OnGetWeaponPrice to override the game's weapon-price lookup and CS_OnBuyCommand to claim legitimate purchases.
- Expanded the market catalogue to 27 CS:S firearms and grenade types.
- Replaced per-purchase inflation with a local Valve-inspired market: separate pistol and non-pistol pools, prior-round purchase-spend ranking, high-demand price increases and low-demand price decreases.
- Added randomized opening prices per map, bounded price moves, floor/ceiling ratios and persistent prices in addons/sourcemod/data/cssmw2_market.kv.
- The local market updates at round start; a timed fallback handles roundless maps.
- The retired Valve worldwide purchase feed is unavailable; a multi-server aggregator remains optional future infrastructure.

## Reinforcements

- Added sm_cssmw2_reinforcement_live_spawn, enabled by default.
- Newly joined reinforcement bots are explicitly respawned into active rounds when needed.
- Added a duplicate-safe loadout queue to avoid double-purchases when the manager and player_spawn event both fire.

## TF2 Level 3 sentry

- Added a dedicated Level 3 sentry controller based on TF2 reference behavior.
- 216 health, 1100 range, 16-damage minigun, 0.10-second fire interval, idle scan arc and smooth yaw/pitch tracking.
- Added 20 guided rockets with 100 damage, 180-unit radius and three-second cooldown.
- Added a 200-shell pool and Engineer-only !sentryrearm action that restores 40 shells and 8 rockets for $300.
- Retains the CS:S/HL2 floor-turret fallback; the TF2 sentry3.mdl model is optional local content.

## Build and validation

- SourcePawn compile succeeded with SourceMod 1.13.0-git7481: 0 errors, 218 warnings.
- No live gameplay validation has confirmed buy-HUD display, live-round respawn or sentry aiming/rocket collision.
- TF2 Skeleton source references and model paths are documented; playable CS:S bot-based Skeleton adaptation is the next implementation phase.
