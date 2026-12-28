# v0.7.3 development changelog

## Native buy HUD

- `!buy` now opens the game's native CS:S `buymenu`.
- The custom scripted shop menu was removed; the existing native weapon-price hook and native purchase tracking remain.

## Shared team ammo

- Added a whole-team reserve-ammo resupply option to the Engineer's Conventional and Support `!ks` menus only.
- `!ks ammo` and `!ammo` are Engineer-only entry points; the server helper enforces the role check.
- The Engineer pays $350 once; reserve ammunition is supplied to every living teammate on their team who has purchased primary/sidearm weapons.
- The Engineer's existing Support-tier Portable Supply remains a separate 45-second-cooldown team supply ability.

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

## v0.7.3-dev2 follow-up

- Removed all calls to the CSTRIKE `CS_GetTranslatedWeaponAlias` native from the market's lookup path. Weapon classname and legacy buy-alias normalization are now handled locally, avoiding repeated failed-signature calls from our market hooks.
- The normal CT USP / T Glock starter pistol is preserved and remains usable without market ownership. Buying a replacement sidearm removes the starter pistol.
- Role selection no longer grants the plugin's assault suit or CT defuse kit; primary weapons and grenades remain purchase-only.
- The paid whole-team ammo service is restricted to Engineer in both doctrine menus and in its command/helper path.

## v0.7.3-dev3 bot, loadout and progression fixes

- Fixed a market initialization race: clients are not marked cash-initialized until CS:S has created the `m_iAccount` property. Delayed spawn loadout application can then initialize the bot's starting cash.
- Ordinary bot roles now receive a fallback team role if their current player model cannot be mapped. Bot loadout application has a tracked direct weapon fallback, so a failed market purchase does not leave an ordinary bot with only a knife.
- All enemy player deaths now award normal kill progression, including deaths of ordinary `bot_quota` bots. Previously, kills on fake-client victims counted only when the victim was a managed MW2 reinforcement.
- Ordinary quota bots now earn Conventional reward stock / Support War Credits and automatically use role-aware rewards. The fourth reinforcement reward remains reserved for humans to avoid recursive bot spawning.
- `!mw2_botdiag` now reports alive bots, missing primaries, unmapped roles and missing doctrines; detailed per-bot weapon/progression state is written to the server console/log.

## Help and scope

- Replaced keybind suggestions on the first `!help` page with in-game commands and controls.
- `!kshelp` remains a help alias.
- Skeleton NPCs remain deferred; existing APC, Helicopter and Gunship call-ins remain the vehicle-support path.

## Assets

The supplied model RAR contains sentry3/dispenser model files and companions. The second RAR contains 60 VMT definitions. The VTF textures those materials reference are absent; they must be supplied before the TF2 building visuals can be considered complete.

## Validation

- Run #39 passed for dev1 with SourceMod 1.13.0-git7481: 0 errors, 229 warnings. Run #44 compiled dev2 with 0 errors and 229 warnings. Run #47 compiled dev3 with 0 errors and 231 warnings. Windows x64 CS:S listen-server runtime tests are still pending.
