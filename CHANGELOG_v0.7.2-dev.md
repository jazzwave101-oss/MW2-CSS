# v0.7.2 development changelog

## Doctrine-aware command menu and quick binds

- `!ks` now opens the correct menu for the selected doctrine:
  - Conventional: killstreak reward stock.
  - Support: Support perk tiers.
- `!perks` remains available as an alias to `!ks`.
- `!ks 1` through `!ks 4` select the relevant Conventional reward or Support tier.
- Active Support abilities still require the player to be alive; passive tier descriptions can be viewed while dead.
- The first `!help` page is now a quick-start/bind sheet, with useful client-console binds first and role reference pages retained behind it.
- Suggested binds include the doctrine-aware `sm_ks` menu, status, market, ammo, War Machine, Engineer sentry rearm and help.

## Start weapon removal

- Default primary, sidearm and grenade slots are stripped as soon as the plugin detects a valid role, before the player chooses a doctrine.
- Changing to another standard CS:S skin and running `!class` removes the old free firearm/grenade loadout and resets doctrine selection.
- All firearms and grenades remain market purchases. Standard knife and objective C4 remain utility exceptions.

## Scope and asset note

- Skeleton NPC gameplay is deferred; no new Skeleton bot system is being added.
- Existing APC, Helicopter and Gunship scripted call-ins remain the vehicle-support path and can be reskinned via their model settings.
- The TF2 Level 3 sentry model is not bundled in the repository. The next visual step requires the local TF2 `sentry3.mdl` model, companions, optional rocket-rack model and buildable materials. Its sequence data is part of the compiled model (plus any external `.ani` companion), while pose/attachment-driven behavior still needs to be wired in CS:S.

## Validation

- GitHub Actions run #27 compiled with SourceMod 1.13.0-git7481: 0 errors, 220 warnings. Windows x64 CS:S listen-server tests are still pending.
