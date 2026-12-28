# v0.7.5-dev6 — death-persistent killstreaks and stable sentry visuals

## Killstreak persistence across lives

- Removed the delayed death penalty that halved fractional Conventional kill progress.
- Death no longer clears unused War Machine shells from the active reward.
- Earned reward stock and Support War Credits continue to persist; role/doctrine changes still reset role-specific progression intentionally.
- Existing per-life cleanup remains for temporary combat effects and Support HE reserve.

## Sentry stability

- Keep the whole sentry model upright while tracking targets. TF2 sentry models use their `aim_pitch` / `aim_yaw` pose parameters; non-TF2 fallback turrets rotate only in yaw.
- Stop playing imported TF2 `fire`, `fire_empty` and `fire_rocket` sequences in CS:S. The sentry stays in the stable idle pose while the scripted hitscan, tracer and firing audio continue.
- Use the per-entity TF2 visual flag when deciding whether pose parameters are available, rather than a global model flag.

## Validation

- Source changes are prepared for SourceMod 1.13.0-git7481 CI compilation.
- Compilation does not verify the in-game model pose or weapon behavior. Please live-test death persistence and sentry aiming/firing in the Windows x64 CS:S listen server.
