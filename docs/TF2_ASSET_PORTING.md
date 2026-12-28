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

### Texture archive history and corrected package

The earlier standalone VMT archive did **not** contain VTF texture images, which initially left its material references unresolved. The later all-in-one RAR supplied by the user is different: it contains the model companions, all 60 VMT definitions and 79 VTF images. That archive was reorganized and adapted for CS:S:

- Material subfolders were moved beneath `materials/models/buildables/` to match the VMT references.
- TF2-only cloak/building-invisibility proxies and unsupported material features were removed or simplified.
- Missing external normal/lightwarp references were redirected to bundled equivalents.
- A final reference pass resolved all 113 VTF references in the adapted VMT set.

The corrected local ZIP should be extracted so that `mw2_tf2_assets/models/buildables/` and `mw2_tf2_assets/materials/models/buildables/` sit under `cstrike/custom/`. Do not put it inside a second folder with the same name. Do not upload the entire TF2 installation or commit Valve-owned binaries to GitHub. Keep these assets in the local CS:S content tree.

## Skeleton NPC scope

The TF2 Skeleton source was audited as a reference, but playable Skeleton NPCs are deferred. Existing scripted APC, Helicopter and Gunship call-ins remain the vehicle-support path; reskinning those call-ins does not require a Skeleton bot system.

## Compatibility

- A TF2 model/material does not register `tf_zombie` or `obj_sentrygun` inside CS:S.
- TF2 VMTs may use shaders/proxies unsupported by CS:S and may need adaptation.
- Keep the HL2 floor-turret fallback if local TF2 material/model rendering is incomplete.
- A successful compile does not prove model animation, collision, buy HUD or dispenser service is correct in-game.

## v0.7.5-dev4 sentry audio and animation refinement

- The supplied Level 3 model contains `fire_empty`, `idle_off`, `fire` and `fire_rocket`; only `idle_off` is now requested by the CS:S controller because the firing sequences can move the entire prop unstably.
- The dev6 controller now stays in the stable `idle_off` sequence even while firing. The previous full-model fire animations were disabled after they were observed to destabilize the prop in CS:S.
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


## v0.7.6-dev7 vehicle, VSAT and class redesign

### APC deployment and collision

- APC deployment now chooses a clear landing point near the relevant team spawn, creates the visual 720 units above it and scripts a controlled descent before ground movement begins.
- The APC visual remains at 85% model scale. The route-clearance and configured entity collision bounds are reduced to 68 × 52 × 52 units; this is separate from the model's Studio hitboxes used for damage registration.
- This change is intended to reduce spawn clipping and obstacle trapping. It is not a navmesh/NextBot port: route following is still the project's SourcePawn controller and requires live testing on different maps.

### VSAT presentation

- Team VSAT and personal recon contact marks use team-filtered glow-sprite temp entities around enemy positions.
- All VSAT contact marks now last four seconds. They do not write positions to the radar or place map markers.
- This is a first-person world-space locator approximation, not a true TF2 through-wall player-outline shader; visibility and client filtering must be confirmed in game.

### Reinforcement equipment and shield integration

- Managed CS:S reinforcement bots now have class-specific weapon kits and $16,000 rather than relying on buy-AI decisions.
- SEAL: M4A1/USP/HE; GSG-9: MP5/USP/flash; SAS: M3/USP/smoke; Elite Crew: M249/Deagle/HE; Arctic: AWP/Deagle/flash.
- GIGN: the shield mod replaces `weapon_elite` by default. The plugin grants the configured shield weapon through `sm_cssmw2_gign_shield_weapon`; the external shield plugin and bot-use companion must also be installed and enabled. The project currently assumes `weapon_elite` as a provisional classname because the GameBanana page exposes no archive/API details in the accessible page view. Confirm the mod's exact weapon classname and bot-use requirements from its downloaded archive before treating the shield as integrated. The project does not bundle that mod.
- Alien Invasion uses ordinary CS:S bots with MP5 or M3 loadouts. These are not native HL2 Combine soldier NPCs.

### Revised agent identities and Conventional rewards

- CT mapping: SEAL (Urban), Pyro (GSG-9), SAS, GIGN.
- SEAL Conventional: Assault APC, Precision Airstrike, Attack Helicopter, SEAL M4A1 team.
- GIGN Conventional: Medical Field, Combat Stim, Team Overheal, GIGN Shield team.
- SAS Conventional: Hunter-Killer area strike, High-Precision Strike, Level 3 sentry, SAS shotgun team.
- Engineer's second Conventional reward is three seconds of invisibility. Phoenix Conventional has Tactical C4 Distribution, War Machine, CT primary-ammo blackout and the Antlion Guardian. C4 distribution grants connected living Terrorists immediately and grants connected dead Terrorists on their next spawn during the same round.
- Pyro's direct-hit and fire-zone ignition durations were extended by approximately two seconds.
- Existing Heavy/Arctic, Demoman/Guerilla and Pyro Conventional reward sets otherwise remain as described in the in-game help.

### Revised Support tiers and area abilities

- SAS Marksman Training/High Caliber affect assault rifles, automatic sniper rifles, AWP and Scout. Recon Tagging remains a contact mark but now follows the four-second VSAT lifetime. Tier 4 calls a helicopter to patrol and strafe the selected area for 90 seconds, with a 180-second cooldown.
- Arctic Support adopts the former Demoknight tree: fire immunity plus full armor, 10% speed, then permanent +20% speed and 20% damage reduction while the doctrine remains selected; Alien Invasion is the tier-4 dropship call-in.
- Guerilla Support adopts the former Heavy tree: full grenade inventory, larger/more damaging explosive shells, 150 HP plus body-shot-equivalent headshot protection without bonus armor, then a seven-barrel explosive dropship volley with a 180-second cooldown.
- Engineer Support gains a free Sentry Beacon menu action at tier 1 (45-second cooldown); its other tiers remain.
- Phoenix Support gains headshot immunity at tier 3 and a single mid-air extra jump at tier 4.

### Optional Half-Life 2 visuals and platform limits

Alien Invasion Dropship uses `npc/combine_gunship/gunship_engine_loop3.wav` when the loose sound file is installed at `cstrike/sound/npc/combine_gunship/gunship_engine_loop3.wav` on the server and clients. The download manifest registers it when present; otherwise the plugin falls back to the stock CS:S plane flyby. `!mw2_assetdiag` reports whether the Combine engine sound is available.

The new optional asset cvars are:

- `sm_cssmw2_model_dropship`
- `sm_cssmw2_model_explosive_barrel`
- `sm_cssmw2_model_combine_smg_soldier`
- `sm_cssmw2_model_combine_shotgun_soldier`

These paths default to conventional HL2 model locations but those assets are not part of the supplied TF2 buildables archive. Install the matching model, VVD, VTX, PHY (where provided) and material files on the server and clients. If models are missing, scripted troop/payload effects can still run with fallback visuals or without the aircraft prop.

The Antlion Guardian and Zombie Swarm still depend on the optional NPCs-in-CS:S extension, which the current Windows x64 CS:S environment does not have. Raising the Antlion health to 1000 does not make that Linux-only NPC dependency available on Windows. Phoenix Conventional's 1000-HP Antlion reward therefore remains unavailable in this Windows build.

### Validation boundary

Dev7 source/config/doc updates are pushed. GitHub Actions run #86 compiled the current PR head with SourceMod 1.13.0.7481: 0 errors and 252 warnings. Compilation does not establish runtime behavior. APC landing/collision, VSAT marker visibility, bot weapon selection, shield integration, dropship visuals/audio, C4 delivery and multi-client effects still need Windows x64 listen-server testing.
