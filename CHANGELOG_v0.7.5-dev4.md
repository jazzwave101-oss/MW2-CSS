# v0.7.5-dev4 — TF2 Level 3 sentry import refinement

## Level 3 sentry visuals and animation
- Uses the supplied model's `fire_empty` sequence when shell ammunition is exhausted.
- Restores `idle_off` while the sentry is acquiring a target or has no visible target.
- Protects the rocket-launch animation briefly so the next minigun shot does not immediately replace it.
- Adds runtime diagnostics for sentry3 MDL/VVD/DX90 VTX/PHY companions, primary Sentry3 VMT/VTF files, the Sentry1 lightwarp VTF and sound availability.

## CS:S-native combat audio and projectile visual
- Keeps minigun damage as CS:S hitscan `DMG_BULLET` with the existing beam tracer, now with the stock M249 firing sample.
- Changes the default scripted grenade world model to the CS:S HE grenade model.
- Sentry rockets use that grenade model with the existing managed scripted flight and custom blast damage/radius.
- Sentry rocket impacts use the stock CS:S HE grenade explosion sample.
- The plugin does not create a TF2 `obj_sentrygun` entity or import TF2's custom rocket/particle classes.

## Validation
- CI compile status: pending for this commit.
- Live model loading, material compatibility, audio and animation need validation in the user's Windows x64 CS:S listen server.