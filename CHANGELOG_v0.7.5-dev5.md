# v0.7.5-dev5 — corrected TF2 buildables and sentry control

## Asset import
- Reorganizes all supplied VMT/VTF folders beneath `materials/models/buildables/` to match the models' `$basetexture` lookup paths.
- Adapts the TF2 VMTs for CS:S by removing the TF2 `building_invis` proxy and cloak-pass setting, removing TF2 rim-light decorations, converting two-texture scrolling materials to static `UnlitGeneric`, and replacing two missing external texture references with included normal/lightwarp assets.
- Validates all 113 texture references found in the converted VMTs against the 79 included VTF files; no referenced textures remain missing.

## Sentry and turret
- Both Level 3 and basic field sentries use a shared eye/upper-torso visible-target scanner.
- The basic field turret now performs an idle sweep, scans 10 times per second, smoothly tracks a visible enemy, and fires a CS:S hitscan shot when aligned.
- If the HL2 floor turret model is unavailable, the field turret falls back to the supplied TF2 Level 3 sentry model.
- Sets `DefaultAnim=idle_off` when creating the TF2 sentry visual, checks `SetAnimation` input acceptance, and avoids restarting the minigun sequence for every shot.
- Adds `!mw2_sentrydiag` with entity, target, pose and sequence diagnostics.

## Validation
- CI compile status: pending.
- Visual texture, turret scan/fire and TF2 sequence playback still require a live Windows x64 CS:S listen-server test.