# TF2 asset and entity-behavior porting plan

This repository targets Counter-Strike: Source (Source 1). We now have the actual TF2 server-side reference code through Valve's public Source SDK 2013 repository, but the TF2 entity classes are compiled into TF2's game DLL and are not registered inside CS:S.

## Actual source references

- Skeleton implementation: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/halloween/zombie/zombie.cpp
- Skeleton declaration and locomotion/path-cost code: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/halloween/zombie/zombie.h
- Skeleton targeting and melee: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/halloween/zombie/zombie_behavior/zombie_attack.cpp
- Skeleton special attack: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/halloween/zombie/zombie_behavior/zombie_special_attack.cpp
- TF2 sentry implementation: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_sentrygun.cpp
- TF2 sentry declaration: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_sentrygun.h

Do not copy those C++ files wholesale into this CS:S SourcePawn plugin. The SDK uses TF2-specific classes, team rules, attributes, NextBot APIs, nav mesh, particles, game events and server entities. Recreate the required behavior against CS:S APIs first; consider native C++ only where SourcePawn cannot provide the required engine behavior. Check and follow the SDK's own license before reusing code.

## Skeleton reference behavior

The TF2 server code registers the entity as tf_zombie and uses the model models/bots/skeleton_sniper/skeleton_sniper.mdl.

The source defines three types:

- Normal Skeleton: 50 health, 50-unit attack range, 30 melee damage, and 300-unit run speed. Its locomotion uses 18-unit step/jump limits and a 200-degree-per-second yaw rate.
- Mini Skeleton: half model scale, 40-unit attack range and 20 melee damage. The normal spawn health is retained.
- Skeleton King: dedicated boss model, 2x scale, 1000 health, 100-unit attack range and 100 melee damage, plus its special-attack state.

The normal Skeleton's AI keeps its current chase target for a minimum focus period, otherwise picks the nearest eligible player or enemy Skeleton. It uses NextBot pathfinding, rejects unreachable/spawn-room targets, and ignores certain invisible/disguised/ghost states. It swings within 150 units but only connects inside its actual attack range, with a randomized 0.8–1.2-second melee cooldown. A normal Skeleton killed by a combat character creates three Mini Skeletons.

### CS:S implementation path

The practical first port is to use CS:S native bots for real player collision and navmesh pathing, then give them the Skeleton model and a custom melee-only combat controller:

1. Spawn a managed bot on the opposing team and apply the skeleton model/skin.
2. Remove primary/secondary firearms and equip a melee weapon or scripted claw attack.
3. Apply the TF2 health, speed, swing range, damage and cooldown values above.
4. Keep target focus briefly, then reacquire the nearest valid enemy.
5. On normal Skeleton death, spawn three smaller Mini Skeleton bots with the mini values.
6. Add king behavior as a separate boss variant only after normal and mini behavior are stable.

This is not yet implemented. The Monster extension remains a separate native-NPC workstream; a CS:S bot-based Skeleton is the safer first playable adaptation because the bot already has real CS:S navigation.

## Level 3 sentry reference behavior

The TF2 source uses these models:

- models/buildables/sentry1.mdl
- models/buildables/sentry2.mdl
- models/buildables/sentry3.mdl
- models/buildables/sentry3_rockets.mdl

The stock sentry range is 1100 units. The Level 3 minigun uses 16 damage per bullet and fires on a 0.10-second interval when aligned. The sentry uses a 50-degree idle search arc, selects visible enemies, and fires rockets on a separate three-second cooldown. It has finite shell/rocket ammunition and TF2 re-supplies buildings through the Engineer wrench system.

### CS:S implementation status

The v0.7.1 development branch contains a Level 3 combat controller:

- 216 health.
- Nearest-visible-enemy selection.
- Idle sweep and smooth yaw/pitch tracking.
- 16-damage minigun at 0.10 seconds.
- 20 rockets with 100 damage / 180-unit blast radius and three-second launch cadence.
- CS:S managed projectile collision, explosion and team filtering.

It still uses the existing CS:S floor-turret model by default. It now has an Engineer-only !sentryrearm action that restores 40 shells and 8 rockets for $300 near an allied sentry. It does not yet reproduce TF2's upgrade construction animation, pose-parameter turret head, alternating muzzle attachments, wrench animation/metal economy, Wrangler control/shield, sapper disable states or original TF2 sound/particle assets.

## What is needed from the local TF2 installation

The source code is already public; the missing part for the visual pass is the local game content. From the TF2 installation's tf directory, prepare a ZIP containing only:

- models/bots/skeleton_sniper/
- models/bots/skeleton_sniper_boss/ (optional boss variant)
- models/buildables/
- materials/models/bots/
- materials/models/buildables/

Include all companion model files (.mdl, .vvd, .vtx variants and any .phy files present) and every material/texture referenced by those models. Do not upload the entire TF2 installation. Do not commit these Valve binaries to this repository; keep them local to the test server or share them in the conversation for compatibility inspection.

Optional later assets:
- The relevant TF2 sentry fire/rocket sound scripts and sound files.
- The particle files referenced by sentry muzzle/rocket effects and Skeleton hit/death effects.

Once the asset archive is available, we can inspect model names, companion files, material shader requirements, skin indices, attachments and pose parameters. Then we can make an optional local-only asset manifest and a CS:S-compatible fallback.

## Integration constraints

- A TF2 model or material does not register tf_zombie or obj_sentrygun inside CS:S.
- A TF2 model may reference shader features or attachment names that need adaptation on the CS:S branch.
- Keep CS:S/HL2 fallbacks and leave optional TF2 model convars disabled until local testing confirms they render.
- Keep the SourcePawn gameplay plugin independent of the unvalidated Monster native extension.
