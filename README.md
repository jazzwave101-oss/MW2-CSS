# CS:S MW2 Killstreaks & Doctrines

A Counter-Strike: Source (Source 1) gameplay project bringing MW2-style killstreaks, role doctrines, purchased weapons, dynamic prices, reinforcement squads and battlefield support into a CS:S listen or dedicated server.

## Current development state

The active gameplay work is on branch `feature/v0.7.0-gameplay`. It contains the imported v0.6.0 SourcePawn baseline and the first v0.7.0 gameplay pass.

**Latest build:** SourcePawn compiled successfully with SourceMod **1.13.0-git7481**, matching the reported server build. The latest recorded compile has 0 errors and 216 warnings. This proves the script compiles; it does not replace live-game testing. See [GitHub Actions](https://github.com/jazzwave101-oss/MW2-CSS/actions).

## v0.7.0 gameplay changes (compile-verified)

- **Demand-based weapon market:** use `!buy` / `!market`; popular weapons become more expensive server-wide, then cool down over time.
- **No free class guns:** primary weapons, pistols and grenades must be purchased. Knife, objective C4, armour and CT defuser remain free.
- **Market pickup enforcement:** unpurchased weapon entities cannot be picked up as a workaround for the shop.
- **Bot progression:** managed reinforcement bots earn kill progression and autonomously use Conventional killstreaks.
- **Bot doctrines:** managed bots choose Conventional or Support doctrine and Support bots use role-specific abilities.
- **Persistent reinforcements:** managed CS:S bots default to 180 seconds and persist across round transitions. HL2 NPC lifetime is also configured to 180 seconds.
- **Death penalty:** dying halves accumulated kill progress rather than resetting it outright.

See [v0.7.0 gameplay notes](docs/V0.7.0_GAMEPLAY.md) and [the development changelog](CHANGELOG_v0.7.0-dev.md) for exact behavior and convars.

## Project tracks

- **Gameplay plugin:** SourcePawn owns menus, role/doctrine progression, market purchases, bot decision logic, reinforcement scheduling and scripted vehicles/air attacks.
- **Native Monster extension:** separate optional C++ workstream based on `npcs-in-css`. The current Windows x64 probe is only an extension-loader/ABI test, not a completed NPC port.
- **TF2 assets and behavior:** the v0.7 branch now has an initial Skeleton-inspired target-acquisition/steering adapter for the APC and bombers. It is a SourcePawn recreation, not TF2's native entity or AI code. TF2 models/materials are still not bundled. See [TF2 asset porting notes](docs/TF2_ASSET_PORTING.md).

## Key documentation

- [Roadmap](ROADMAP.md)
- [Architecture and boundaries](docs/ARCHITECTURE.md)
- [Feature specifications](docs/FEATURE_SPECS.md)
- [v0.7.0 gameplay details](docs/V0.7.0_GAMEPLAY.md)
- [TF2 asset and Skeleton behavior porting plan](docs/TF2_ASSET_PORTING.md)
- [Monster extension probe](extensions/monster-probe/README.md)

## Compatibility and safety boundaries

- This is a **Counter-Strike: Source / Source 1** project. CS2 / Source 2 binaries and server plugins are not directly compatible.
- The gameplay plugin can run without the optional Monster extension.
- A model prop is not automatically a native NPC with AI, navigation, schedules or relationships.
- A TF2 model or asset does not import its TF2 server-side entity class into CS:S.
- Do not commit Valve game assets or untested DLLs to this repository.
- Mark features as planned, compile-verified, runtime-tested or live-tested accurately.

## Builds

The SourcePawn workflow downloads the compiler package for SourceMod 1.13.0-git7481, compiles `scripting/css_mw2_doctrines.sp` and uploads `css_mw2_doctrines.smx` as a workflow artifact. The separate Monster workflow builds `monster.ext.dll` for Windows AMD64. Download the appropriate artifact from the successful Actions run; workflow artifacts expire according to their configured retention.
