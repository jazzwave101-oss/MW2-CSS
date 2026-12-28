# TF2 buildable assets and entity-behavior reference

This repository targets Counter-Strike: Source (Source 1). TF2's server entity classes are compiled into TF2's game DLL and are not registered inside CS:S. We therefore recreate the required behaviors in SourcePawn and use local TF2 models/materials as visuals.

## Source references

- TF2 sentry implementation: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_sentrygun.cpp
- TF2 sentry declaration: https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_sentrygun.h

Do not copy TF2 C++ implementation wholesale into the CS:S SourcePawn plugin. The SDK uses TF2-specific classes, team rules, attributes, particles, game events and server entities. Check and follow the SDK's license before reusing code.

## Current Level 3 sentry controller

The plugin recreates a Level 3 sentry with:

- 216 health and 1100-unit target range.
- Nearest visible enemy acquisition and a ±50-degree idle search.
- Smooth yaw/pitch tracking.
- 16-damage minigun shots at a 0.10-second interval.
- Finite shell and rocket ammunition; rockets deal 100 damage with a 180-unit radius on a three-second cadence.
- The local TF2 `sentry3.mdl` visual is selected when present; the HL2 floor turret remains the fallback.
- The controller writes TF2 model pose parameters `aim_pitch` and `aim_yaw` while keeping the model's base upright. It now holds the stable `idle_off` sequence: the imported full-model firing sequences were disabled after they caused unstable prop motion in CS:S. Firing remains visible through hitscan damage, the tracer and stock M249 audio.
- The minigun uses CS:S hitscan bullet damage (`DMG_BULLET`) with a beam tracer and the stock M249 firing sample. Rocket visuals use the stock CS:S HE grenade world model by default; the SourcePawn payload controller supplies the movement, blast radius/damage and stock HE explosion sample. Friendly bullet or knife hits service an allied sentry: each accepted hit restores up to 40 shells, 8 rockets and 45 health (capped at 216) for $300. A short hit cooldown prevents repeated service from one continuous hit event.

It is still a SourcePawn-managed prop rather than TF2's native `obj_sentrygun`. The current pass does not yet use TF2's original wrench animation/metal system, alternate muzzle attachment origins, Wrangler shield or sapper states. Rocket visuals currently use the existing managed projectile system.

## Engineer dispenser

The plugin supports the TF2 Level 3 dispenser model `models/buildables/dispenser_lvl3.mdl`. The Engineer can deploy one via the shared doctrine-aware `!ks` menu or `!ks dispenser`. Defaults: $1,200, 45-second deployment cooldown, 300 HP, 320-unit service radius and 180-second lifetime. Each one-second tick heals nearby living teammates by 8 HP, restores 4 armor and tops up their primary/sidearm reserve ammunition. Only team members receive its services; enemy small-arms fire can destroy the structure.

This recreates the useful dispenser support loop, not the native TF2 building class or its full construction/upgrade animation sequence.

## Local buildables assets received

The two user-supplied `buildables.rar` archives were inspected separately because they had the same filename.

### Model archive

The model archive includes, among others:

- `sentry3.mdl`, `sentry3.vvd`, `sentry3.dx90.vtx`, `sentry3.phy`
- `sentry3_rockets.mdl`, `sentry3_rockets.vvd`, `sentry3_rockets.dx90.vtx`
- `dispenser_lvl3.mdl`, `dispenser_lvl3.vvd`, `dispenser_lvl3.dx90.vtx`, `dispenser_lvl3.phy`
- Other sentry levels, dispenser light variants, gibs and supporting buildables.

Copy the archive's `buildables/` contents into `cstrike/models/buildables/`.

### Material-definition archive

The second archive includes 60 VMT material definitions under `buildables/`. Copy those into `cstrike/materials/models/buildables/`.

### Missing texture files

The VMT archive did **not** contain VTF texture images. The inspected sentry3 VMTs reference:

- `materials/models/buildables/sentry3/Sentry3.vtf`
- `materials/models/buildables/sentry3/Sentry3_normal.vtf`
- `materials/models/buildables/sentry3/Sentry3_blue.vtf`
- `materials/models/buildables/sentry3/4rockets.vtf`
- `materials/models/buildables/sentry1/Sentry1_lightwarp.vtf`

The dispenser VMTs also refer to VTF files such as `dispenser.vtf`, `dispenser_blue.vtf`, `dispenser_phongmask.vtf`, `dispenser_screen.vtf`, `dispenser_upgrades_animated.vtf`, `dispenser_upgrades_blue.vtf`, `dispenser_upgrades_red.vtf` and `dispenser_upgrades_selfillum.vtf` under `materials/models/buildables/dispenser/`.

The plugin asset paths are relative to the CS:S game search path: model companions go under `models/buildables/`, and VMT/VTF files go under `materials/models/buildables/`. A local override folder should therefore contain `mw2_tf2_assets/models/buildables/` and `mw2_tf2_assets/materials/models/buildables/`. The VTFs must preserve the basenames referenced by each VMT. `!mw2_assetdiag` reports the key sentry model, VMT and VTF files.

Do not upload the entire TF2 installation or commit Valve-owned binaries to GitHub. Keep game assets in the local CS:S content tree.

## Skeleton NPC scope

The TF2 Skeleton source was audited as a reference, but playable Skeleton NPCs are deferred. Existing scripted APC, Helicopter and Gunship call-ins remain the vehicle-support path; reskinning those call-ins does not require a Skeleton bot system.

## Compatibility

- A TF2 model/material does not register `tf_zombie` or `obj_sentrygun` inside CS:S.
- TF2 VMTs may use shaders/proxies unsupported by CS:S and may need adaptation.
- Keep the HL2 floor-turret fallback if local TF2 material/model rendering is incomplete.
- A successful compile does not prove model animation, collision, buy HUD or dispenser service is correct in-game.

## v0.7.5-dev4 sentry audio and animation refinement

- The supplied Level 3 model contains `fire_empty`, `idle_off`, `fire` and `fire_rocket`; only `idle_off` is now requested by the CS:S controller because the firing sequences can move the entire prop unstably.
- The controller now returns to `idle_off` while acquiring a target or lacking a visible target, uses `fire_empty` after shell ammunition is exhausted, and briefly protects the rocket firing animation from immediate overwrite.
- The minigun remains a CS:S hitscan bullet with a beam tracer and now uses the stock `weapons/m249/m249-1.wav` sound.
- The sentry rocket uses the stock CS:S HE grenade world model by default and keeps the managed scripted trajectory/damage. Its impact plays `weapons/hegrenade/explode5.wav`.
- `!mw2_assetdiag` now reports the primary sentry MDL companions, important sentry VMT/VTF files and both CS:S sound files.
- These changes still require live Windows x64 CS:S testing; CI compile success alone cannot verify model materials or animation playback.
## v0.7.5-dev5 sentry control and material import

- Both Level 3 and basic field sentries now acquire visible enemies using eye and upper-torso traces. The basic turret scans at 10 Hz, sweeps ±65 degrees while idle, smoothly tracks a target and fires only once aligned.
- If the optional HL2 floor turret model is missing, the basic field turret reuses the supplied TF2 Level 3 sentry model, including its pose/animation support.
- The TF2 model receives `DefaultAnim=idle_off` at spawn. Animation input acceptance is checked and a failure is written to the server log. The minigun animation is no longer reset on every 0.10-second bullet.
- Added `!mw2_sentrydiag` to report active sentries, current target, health, yaw/pitch, sequence/cycle and selected visual model.
- The new uploaded RAR contains 60 VMTs and 79 VTFs. Its materials were one directory too high relative to `$basetexture` paths, so they are now placed under `materials/models/buildables/`. TF2 cloak/building-invisibility proxies were removed, and missing external lightwarp/normal references use included TF2 textures.
- The corrected local asset ZIP contains 87 MDL files plus VVD/VTX/PHY companions, all 60 VMTs and 79 VTFs. Texture reference validation found no missing VTF references in the adapted VMTs.
- This implementation remains a SourcePawn simulation, not TF2's native building entity. Compile success still requires live CS:S testing for firing, rotation, sequence playback and material rendering.

## v0.7.5-dev6 sentry stability and life-persistent progression

- Keep both Level 3 and field sentry prop roots level; TF2 sentry visuals aim through `aim_pitch` / `aim_yaw` pose parameters, while non-TF2 fallback turrets rotate in yaw only.
- Stop requesting the imported TF2 firing sequences (`fire`, `fire_empty`, `fire_rocket`) in CS:S. The stable idle pose remains, while bullet damage, tracers and sounds communicate firing.
- Death no longer halves Conventional progress or clears unused War Machine shells. Reward stock and Support War Credits also remain; short-lived combat effects and per-life support grenade reserves still follow their existing death cleanup.
