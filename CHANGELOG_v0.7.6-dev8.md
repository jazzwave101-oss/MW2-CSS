# v0.7.6-dev8 — Compact Militia APC

## APC visual
- Replaced the Half-Life 2 APC visual with the stock Counter-Strike: Source Militia van model: `models/props/cs_militia/van.mdl`.
- Reduced the visual to 35% model scale to target roughly the footprint of the large Militia crate.
- Kept the navigation hull independent of the studio hitboxes: 44 × 28 × 36 units. The smaller hull is used consistently for spawn clearance, route traces and obstacle checks.
- Lowered the scripted turret origin to match the compact chassis.

## APC movement
- Added a scripted jump arc when normal route and lateral steering cannot pass a low obstacle.
- Defaults: 84-unit jump height, 128-unit travel distance and 0.58-second duration.
- The jump is validated against a clear vertical lift, elevated travel path and a valid landing surface before starting.
- Added tuning ConVars: `sm_cssmw2_apc_model_scale`, `sm_cssmw2_apc_jump_height`, `sm_cssmw2_apc_jump_distance`, and `sm_cssmw2_apc_jump_duration`.

## Validation
- Source changes committed to the existing v0.7.6 development branch.
- Compile and Windows x64 live behaviour still require verification. In particular, confirm the model visual, crate-scale appearance, landing alignment, and jump clearance in-game.
