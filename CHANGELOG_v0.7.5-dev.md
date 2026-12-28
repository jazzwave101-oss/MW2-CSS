# v0.7.5 development changelog

## Sentry and turret models

- Added a dedicated `sm_cssmw2_model_turret` path for the basic Engineer field turret; the TF2 Level 3 sentry continues to use `sm_cssmw2_model_sentry`.
- Added `!mw2_assetdiag` to report APC, sentry, field turret, rocket, grenade and dispenser file presence and precache indices.
- Added clear startup errors when the sentry or basic turret model is not available.

## Hunter-Killer and demolition strikes

- Reworked Hunter-Killer from a beam plus instant damage into a managed rocket payload with impact-time damage.
- Added orange/yellow projectile tints, a stock CS:S grenade-model fallback, and a delayed tracer/impact fallback when no missile model is available.
- Ground-snapped aerial strike target coordinates.
- Tightened the Mixed Assault (T Guerilla / Demoman Demolition Strike) rocket and grenade scatter to 45% of the previous footprint.

## APC movement

- Added an open-spawn search around team spawn, scoring ground candidates by full-chassis clearance and available escape directions.
- Increased the approximate APC model scale and movement clearance hull.
- Expanded steering directions and simulated jump heights; added lateral recovery before the APC gives up on a blocked route.
- This remains a scripted prop controller, not a TF2 native NextBot or navmesh port.

## Team balance, agent selection and ambience

- Added `sm_cssmw2_disable_engine_autobalance` (default 1), which disables `mp_autoteambalance` and `mp_limitteams` while the plugin is loaded and restores their original values on plugin unload.
- Added buy-time `joinclass` interception for living players. An agent change queues the selected model for next spawn rather than forcing suicide.
- Blocked `kill` and `explode` during the buy window.
- Removed the recurring doctrine popup each round and replaced it with a one-time agent-change tip.
- Added CS:S stock overhead helicopter sounds for chopper calls and plane sounds for Gunship/jet calls.

## HL2 NPC status

- Kept `sm_cssmw2_hl2npc_enabled` at 0. The Windows x64 native NPC extension is not available in this branch, so true HL2 NPC reinforcements remain disabled.

## Validation

- GitHub Actions run #52330039132 compiled with SourceMod 1.13.0-git7481: **0 errors, 213 warnings**.
- The branch is compile-verified, not live-game-tested. Model presence, turret spawning, missile impacts, APC navigation, native team balance, class command behavior and sound playback all require the Windows x64 listen-server test plan.
