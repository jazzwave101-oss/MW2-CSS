# v0.7.3 development changelog

## Native buy HUD

- `!buy` now opens the game's native CS:S `buymenu`.
- The custom scripted shop menu was removed; the existing native weapon-price hook and native purchase tracking remain.

## Shared team ammo

- Added a whole-team reserve-ammo resupply option to both Conventional and Support versions of the shared `!ks` menu.
- `!ks ammo` and `!ammo` activate the same service.
- The activator pays $350 once; reserve ammunition is supplied to every living teammate on their team who has purchased primary/sidearm weapons.

## Scout War Machine

- Removed the manual `!warfire` action and its bind instruction.
- The armed Conventional Scout now fires explosive shells with primary fire (M1).
- Five shells, 0.65-second cooldown; ordinary primary fire is suppressed while the reward is armed and restored after the shells are spent.

## TF2 Level 3 sentry

- The supplied `sentry3.mdl` model is now the default when available; the HL2 floor turret remains a fallback.
- Added pose-parameter control for `aim_pitch` and `aim_yaw`.
- Requests the model's `idle_off`, `fire` and `fire_rocket` sequences.
- Removed `!sentryrearm`; friendly bullet or knife hits service the allied sentry.
- Each accepted service hit costs $300 and restores up to 40 shells, 8 rockets and 45 HP (216 HP cap).

## Engineer dispenser

- Added the TF2 Level 3 dispenser model path and Engineer deployment.
- The shared `!ks` menu exposes dispenser deployment for Engineers in either doctrine; `!ks dispenser` is also accepted.
- Default deployment: $1,200, 45-second cooldown, 300 HP and 180-second lifetime.
- Within 320 units, living teammates receive +8 HP, +4 armor and reserve-ammo top-ups each service tick.

## Help and scope

- Replaced keybind suggestions on the first `!help` page with in-game commands and controls.
- `!kshelp` remains a help alias.
- Skeleton NPCs remain deferred; existing APC, Helicopter and Gunship call-ins remain the vehicle-support path.

## Assets

The supplied model RAR contains sentry3/dispenser model files and companions. The second RAR contains 60 VMT definitions. The VTF textures those materials reference are absent; they must be supplied before the TF2 building visuals can be considered complete.

## Validation

- GitHub Actions run #39 passed with SourceMod 1.13.0-git7481: 0 errors, 229 warnings. It includes the buildable download manifest. Windows x64 CS:S listen-server runtime tests are still pending.
