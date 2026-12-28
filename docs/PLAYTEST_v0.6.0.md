# Existing v0.6.0 playtest baseline

This repository's initial documentation is based on the user's previously prepared `CS_S_MW2_Doctrines_v0.6.0_Source` package.

The package describes a standalone SourcePawn adaptation for CS:S and CSS:DM, not a direct port of TF2 entities, TF2Attributes or MvM bot AI.

## Reported v0.6.0 contents
- Conventional and Support doctrines, role mapping and killstreak rewards.
- Fractional kill progress: ordinary deaths halve active progress.
- Native CS:S bot reinforcement squads, with a 300 HP setting.
- Scripted APC, sentry, helicopter and bomber behavior.
- CSS:DM loadout coordination and setup notes.
- Optional HL2 NPC support disabled by default pending extension compatibility checks.

## Validation caveat
The v0.6.0 package explicitly states that it passed static source checks only. It was not compiled with the matching `spcomp` and was not live-tested after its changes. Do not treat it as compiler-certified. The source and configuration still need to be imported into this repository from the original archive, then compiled and tested against the target server.

## Asset caveat
No Valve-owned models or materials should be committed here. The original package documents assets to extract from licensed installations and install separately.
