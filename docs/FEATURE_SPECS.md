# Feature specifications — v0.7.4 development

## Native CS:S weapons and economy boundary

- Role and doctrine selection changes abilities and progression only; it no longer removes or grants player firearms, sidearms, grenades, armor or defuse kits.
- The plugin does not install a weapon-ownership hook, block dropped-weapon pickup, intercept buy commands, override native prices, assign starting cash or reward kill cash.
- CS:S controls player starting equipment, weapon pickup/replacement, weapon selection, buying restrictions and money through its native systems, including `mp_startmoney`.
- Ordinary quota bots and managed reinforcement bots keep firearms selected by native CS:S bot AI. Role identity still controls their MW2 abilities, Support logic, skins and reinforcement health.
- The plugin no longer imposes class firearm lists such as M4A1, MP5 or AWP on bots.

## Doctrine menus and free Engineer team ammunition

- `!ks` opens Conventional or Support menu based on doctrine; `!perks` remains an alias.
- Engineer-only team ammo resupply is available from either `!ks` menu and via `!ks ammo` / `!ammo`.
- The resupply is free and supplies reserve ammo to living teammates who have a primary and/or sidearm. It starts a 60-second per-Engineer cooldown only when ammo is actually supplied.
- Engineer Support Portable Supply remains a separate Support ability.

## Sentry and dispenser service

- Friendly bullets/knife hits service a Level 3 sentry: replenish reserve shells/rockets and restore health. It is free; the existing per-entity service throttle remains.
- Engineer dispenser deployment is free. The one-dispenser-per-owner rule, 45-second cooldown, 300 HP and 180-second lifetime remain.
- The dispenser continues to heal, restore armor and supply reserve ammo to nearby living teammates.

## Orbital VSAT radar recon

- Recon sweep rewards activate a team-wide 10-second radar reveal.
- The plugin finds the CS:S `CCSPlayerResource.m_bPlayerSpotted` send-property offset and hooks the `cs_player_manager` entity with `SDKHook_ThinkPost`.
- During an active VSAT window, enemy player indices are marked in the native spotted-player table; CS:S renders the contacts through its existing radar system.
- Sniper/Scout hit tags create a timed individual radar spot rather than printing each contact's name and distance to chat.
- The radar property is a per-target spotted flag. The team-scoped timer marks only opposing players; each team already sees its own players on the native radar. Live verification is still required for the specific CS:S x64 build.

## Kill progression and bot AI

- Enemy `player_death` events award Conventional kill progress or Support War Credits to the attacker, including ordinary CS:S bots.
- Death continues to halve fractional Conventional progress; reward stock and Support credits carry across rounds.
- Ordinary quota bots and managed reinforcements use role-aware automatic reward/Support logic. The fourth Conventional reward remains excluded from bot AI to avoid recursive reinforcement waves.
- `!mw2_botdiag` remains available for alive-bot, primary-weapon, role and doctrine diagnostics.

## Support Sniper rifle damage

- The Support Sniper damage multiplier applies to assault rifles and automatic sniper rifles: M4A1, AK-47, AUG, SG552, FAMAS, Galil, G3SG1 and SG550.
- AWP and Scout are excluded. Existing multipliers remain 1.18x and 1.30x at the earned Support tiers.
- Other generic temporary damage effects (for example Combat Stim) remain independent.

## Preserved features

- Conventional role-specific killstreaks and Support ability trees.
- Scout M1 War Machine, APC/aircraft/managed payloads, sentry and dispenser controller.
- Native CS:S bot spawning and reinforcement lifetime management.
- TF2 model/material manifests; local Valve assets are not committed to the repository.

## Validation status

v0.7.4-dev1 is **compile-verified** by GitHub Actions run #52324031315 using SourceMod 1.13.0-git7481: 0 errors, 208 warnings. It is not live-game-tested yet. Remaining validation: native player weapon behavior; dropped pickup with full inventory; native bot weapon variety; unchanged money behavior; player/bot kill progression; bot reward use; radar visibility/expiry; free Engineer supply/services; Support Sniper rifle damage.
