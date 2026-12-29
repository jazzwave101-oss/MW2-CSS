# v0.7.6-dev14 — APC guard fallback and HL2 NPC platform note

## APC blocked-route recovery
- Added per-entity APC guard state.
- When the APC has failed to move and all lateral recovery attempts for nine seconds, it latches into guard mode at its last reachable position.
- The target scanner no longer reacquires nearby enemies after guard mode begins, preventing it from immediately restarting the blocked route.
- The APC's turret remains active and can continue engaging enemies from its guard position.
- The blocked-route chat warning is now effectively one-time per APC instead of recurring on every failed movement cycle.

## HL2 NPC deployment note
- The cvar `sm_cssmw2_hl2npc_enabled` remains disabled by default.
- The optional NPCs-in-CS:S native extension is required to register `npc_antlionguard` and `npc_zombie`; changing the cvar alone cannot add these classes.
- The extension maintainer stated on September 25, 2024 that the updated extension supports Linux only. A Windows x64 port requires native extension work and corresponding gamedata, not a SourcePawn config change.
- On a compatible Linux server after successful extension/gamedata installation, set `sm_cssmw2_hl2npc_enabled 1`.

## Validation
- Source updated to v0.7.6-dev14.
- Needs SourcePawn 1.13.x compile verification and live testing in the Windows x64 listen server.
- In-game test: deliberately block an APC, verify it enters guard mode once, ensure no repeated warning appears, and confirm the turret still attacks enemies.
