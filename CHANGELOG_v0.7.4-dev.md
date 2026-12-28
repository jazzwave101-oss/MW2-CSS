# v0.7.4 development changelog

## Native CS:S weapon handling

- Removed the custom market include and its price hooks, purchase tracking, cash initialization/rewards, weapon-ownership tracking, pickup blocking and local price persistence.
- Player role selection no longer strips primary/secondary weapons or grenades. Native CS:S buying and weapon pickup/replacement behavior are left untouched.
- Ordinary quota bots and managed reinforcement bots no longer receive forced role-specific primary weapons, sidearms or grenades. Native CS:S bot AI selects their weapons.
- Removed the plugin's $8,000 starting-cash grant. CS:S `mp_startmoney` now controls starting balances.

## Free Engineer support

- Engineer team ammo resupply remains Engineer-only and is now free, with a 60-second per-Engineer cooldown by default.
- Sentry servicing and dispenser deployment are free. Existing sentry service throttle, dispenser ownership rule, deployment cooldown and lifetime remain.
- Removed Sniper contract kill cash and round cash reward messages.

## Orbital VSAT radar

- Replaced per-contact chat announcements and recon tag chat spam with the CS:S spotted-player radar state.
- Added `cs_player_manager` post-think hook and `CCSPlayerResource.m_bPlayerSpotted` writes.
- Sweep duration is 10 seconds; Sniper/Scout contact tags set individual 10-second spots.
- Radar rendering and team filtering still require live validation in the target CS:S build.

## Support Sniper rifle damage

- Switched the Support Sniper damage multiplier to assault rifles and automatic sniper rifles.
- AWP and Scout are excluded to preserve their native damage profile.

## Validation

- GitHub Actions run #52324031315 compiled with SourceMod 1.13.0-git7481: **0 errors, 208 warnings**. Windows x64 listen-server tests are still pending.
