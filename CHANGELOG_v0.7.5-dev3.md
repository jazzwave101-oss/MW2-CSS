# v0.7.5-dev3 development changelog

## Air units and ambience
- Changed helicopter and plane/jet flyby playback from normal attenuated 3D audio to a map-wide broadcast using SNDLEVEL_NONE.
- Added server-log entries identifying which flyby sample was broadcast.
- Expanded !mw2_assetdiag to show the chopper and gunship model paths, file presence, precache indices and stock overhead sound file presence.
- Added a separate failure report when an aircraft model precaches but the prop_dynamic_override entity fails to spawn.

## Asset archive inspection
- Inspected the supplied mw2_tf2_assets.rar: the archive has a redundant mw2_tf2_assets root folder, places the dispenser/sentry models directly under models/, and places their materials directly under materials/.
- Created a corrected folder-layout ZIP. The archive contains MDL/VVD/DX90 VTX/PHY companions for dispenser_lvl3 and sentry3, and 60 VMTs, but no VTF textures.
- The archive does not include Combine Helicopter or Gunship models; those must be installed separately to see those aircraft.

## Validation
- Build status pending SourceMod 1.13.0-git7481 compile.
- Audio delivery, model loading and aircraft prop creation remain subject to live Windows x64 CS:S testing.
