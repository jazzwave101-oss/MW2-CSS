# v0.7.6-dev12 — Helicopter and managed-asset combat

## SAS Support Helicopter
- Increased loitering support helicopter strafe cadence from one pass per second to a pass every 0.45 seconds.
- Each pass can hit up to four visible enemy players near the marked area, with team-colored tracers.
- If no enemy player is exposed, the helicopter can suppress a visible hostile managed vehicle, sentry, aircraft or incoming payload.
- Added occasional HE grenade drops toward enemy clusters beneath the current orbit. A valid drop uses a falling grenade prop and the existing blast system; it retries sooner when no suitable enemy cluster is present.

## Team-aware managed-asset combat
- Added a shared line-of-sight target finder for hostile managed props: APCs, sentries, dispensers, helicopters/gunships/bombers, rockets and grenades.
- APCs and managed sentries can now acquire hostile managed props in addition to living enemy players.
- Ordinary CS:S bots and MW2 reinforcement bots receive a scripted anti-asset firing pass. Armed bots can damage the nearest visible hostile managed prop with weapon-appropriate simulated bullet damage and a team-colored tracer when no exposed enemy player is close.
- Friendly assets are excluded by managed team ownership; enemy attacks are attributed to the firing bot.

## Native AI boundary
- Stock CS:S bot AI does not expose a SourceMod callback for adding arbitrary prop_dynamic_override entities to its native enemy list. The anti-asset pass simulates target acquisition, bullet damage and tracers; it does not provide native pathfinding or rewrite the bots' internal threat priorities.
- Compile verification is not a substitute for live testing. Test helicopter strafes/grenade drops and bot fire against each asset type, including same-team and enemy-team cases.
