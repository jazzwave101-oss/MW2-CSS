# v0.7.5 Windows x64 CS:S listen-server test plan

The v0.7.5 source is compile-verified by GitHub Actions run #52330039132 using SourceMod 1.13.0-git7481 (**0 errors, 213 warnings**). Nothing in this pass is live-game-tested yet.

## 1. Install

1. Back up `addons/sourcemod/plugins/css_mw2_doctrines.smx` and `cfg/sourcemod/css_mw2_doctrines.cfg`.
2. Install the v0.7.5 plugin and matching config. Do not reuse a v0.7.4 config without adding the new cvars.
3. Leave `sm_cssmw2_hl2npc_enabled "0"`; the native Windows x64 HL2 NPC extension is not implemented in this branch.
4. Run `sm plugins reload css_mw2_doctrines` or restart the listen server, then check startup output for missing model paths.

## 2. Required model folders

All paths are relative to your CS:S mod directory, usually `...Counter-Strike Source`**`cstrike`**.

**TF2 Level 3 sentry**
- Model and companions: `cstrike/models/buildables/sentry3.mdl`, `sentry3.vvd`, `sentry3.dx90.vtx`, `sentry3.phy` (plus any companions referenced by the MDL).
- Materials: `cstrike/materials/models/buildables/sentry3/` containing the VMTs and their referenced VTFs.
- The previous two supplied RARs contained the model companions and VMTs but not the VTF texture files.

**TF2 Level 3 dispenser**
- Model and companions: `cstrike/models/buildables/dispenser_lvl3.mdl` plus its VVD/VTX/PHY companions.
- Materials: `cstrike/materials/models/buildables/dispenser/` with its VMT/VTF tree.

**Basic Engineer field turret**
- The new default is `models/combine_turrets/floor_turret.mdl`.
- Put that model and its companions under `cstrike/models/combine_turrets/`; put matching materials under `cstrike/materials/models/combine_turrets/`.
- This HL2 turret is separate from the TF2 sentry archive. You can change `sm_cssmw2_model_turret` to another valid local model path.

The server model diagnostic is `!mw2_assetdiag`. It reports whether the configured model file exists and whether the model was precached. It does not check every companion or VTF file; consult the server console for Source engine model/material errors.

## 3. Sentry and turret spawn

1. Deploy a basic Engineer turret and a TF2 Level 3 sentry separately.
2. Run `!mw2_assetdiag`; verify TF2 sentry and field turret both report a file and a nonzero precache index.
3. Confirm both entities spawn and have visible geometry. Purple/checkerboard textures indicate missing VMT/VTF dependencies, not necessarily a failed entity spawn.
4. Repair the Level 3 sentry with friendly bullets or knife and confirm shell/rocket/health servicing.

## 4. Hunter-Killer

1. Aim at an opposing player and activate Hunter-Killer.
2. Confirm an orange missile travels toward the target and damage occurs only at impact.
3. Aim at ground and confirm the area-impact variant works.
4. If the missile MDL is absent, confirm the tracer/delayed-impact fallback works and inspect the log for model-path errors.
5. Verify the missile does not immediately hit its owner or become blocked by its own carrier.

## 5. Demolition Strike and air ambience

1. As T Guerilla / Demoman, activate Demolition Strike and aim at a clearly visible floor point.
2. Confirm the impact center matches the selected ground point and the 18-payload Mixed Assault footprint is tighter than the previous wide scatter.
3. Confirm helicopter call-ins play `ambient/overhead/hel1.wav` or `hel2.wav`.
4. Confirm Gunship/plane call-ins play one of `ambient/overhead/plane1.wav`, `plane2.wav`, or `plane3.wav`.
5. Verify the sounds are spatially associated with the strike area and do not loop or persist after the pass.

## 6. APC movement and team balance

1. Test APC call-ins on Dust2, Italy and one map with tight corridors.
2. Confirm the APC searches for an open point near the summoning team's spawn instead of spawning in the middle of a wall or cramped spawn doorway.
3. Observe the larger clearance/hitbox, steering around corners, simulated jumps and lateral unsticking attempts.
4. Confirm that when a route remains impossible, the APC safely stops at its last reachable position rather than repeatedly colliding forever.
5. Verify `mp_autoteambalance 0` and `mp_limitteams 0` while the plugin is active. Unload the plugin and confirm the previous values return.
6. Run a reinforcement call-in, finish a round, and confirm native auto-balance no longer moves the summoned bots to the other team.

## 7. Agent selection and doctrine reminder

1. During buying time, use the normal CS:S agent/class selection and choose another skin (for example CT GSG-9 to GIGN or T Leet to Guerilla).
2. Confirm the current alive player does not die or immediately change model; a message says the agent is queued for next round.
3. Confirm the queued model is applied on the player's next spawn and the role mapping follows that model.
4. Try `kill` and `explode` during buying time; both should be blocked with an explanatory message.
5. Try selecting an agent after buying time; the request should be refused and current agent retained.
6. Confirm the old recurring doctrine popup no longer appears every round. The agent-change hint is shown once after joining; a role change can prompt doctrine selection when needed.

## 8. HL2 NPC boundary and existing systems

- `sm_cssmw2_hl2npc_enabled` remains `0`. The full-sized Windows x64 Monster candidate is compile-only, with no validated CS:S x64 gamedata. Do not copy it into the live server extensions folder.
- `!mw2_npcdiag` may be run safely without the candidate installed; it reports whether `npc_antlionguard` and `npc_zombie` are registered by the active game/extension environment.
- After a runtime-validated Monster build is available on an isolated server, install the complete matching upstream dependency set and test entity creation, AI, team hostility, health, assets, expiry and cleanup before enabling the cvar.
- Conventional/Support menus, kill progress, Support War Credits, bot reinforcement behavior and Scout M1 War Machine should remain functional.
- TF2 dispenser, APC, helicopter, gunship, payload and sentry behavior should be regression-tested after these changes.

