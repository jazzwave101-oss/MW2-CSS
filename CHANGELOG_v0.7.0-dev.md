# v0.7.0 development changelog

## Gameplay

- Imported the v0.6.0 SourcePawn source and server configuration into the development branch.
- Added a server-wide demand-priced weapon market exposed through `!buy` / `!market`.
- Disabled the standard CS:S buy commands and blocked unpurchased weapon pickups.
- Removed free primary, secondary and grenade grants from role loadouts; bots purchase their assigned weapons too.
- Added $8,000 starting cash, $300 per eligible kill, 8% inflation per demand point, a 100% inflation cap and one-point demand decay every 60 seconds.
- Managed reinforcement bots now select Conventional or Support doctrine, earn progression, autonomously activate killstreaks or role-specific Support abilities, and buy their weapon loadouts.
- Managed reinforcement bots default to a 180-second lifetime and survive round transitions.
- HL2 NPC call-in lifetime defaults to 180 seconds; pending waves and active NPCs are no longer removed by `round_end`.
- Updated in-game help text to explain the market and reinforcement rules.

## Build and validation

- Added a Windows GitHub Actions SourcePawn build using SourceMod 1.13.0-git7481 to match the reported server compiler/runtime.
- Latest recorded build: successful compile and artifact upload, **0 compile errors, 216 warnings**.
- No live CS:S gameplay test has been performed for these v0.7.0 changes yet.
- TF2 assets and the TF2 Skeleton behavior adapter remain future work; no Valve game assets are included.
