# How to help test and extend v0.7.1

The SourcePawn build is compile-verified. The next useful contribution is runtime evidence from the actual Windows x64 CS:S listen server.

## 1. Verify the native buy HUD

1. Back up css_mw2_doctrines.smx, cfg/sourcemod/css_mw2_doctrines.cfg and addons/sourcemod/data/cssmw2_market.kv (if present).
2. Install the v0.7.1 plugin and config.
3. Start a new map, join a buy zone and open the normal CS:S buy menu.
4. Check the prices displayed for an M4A1, AWP, pistol and grenade.
5. Buy one item, finish the round and check its price at the next round.
6. Change map and check whether the market table persists.

Please send a screenshot of the buy menu, the cash balance before/after a purchase, the data/cssmw2_market.kv file after a round or two, and any SourceMod error-log entries. The custom !buy menu should show the same price table.

## 2. Verify live-round reinforcements

During an active round, call a reinforcement reward. Confirm that the bot joins the intended team, spawns before the round ends, receives its role/doctrine and purchased weapons once, fights during the live round, remains for its three-minute lifetime and survives a round transition.

If it remains dead or joins the wrong team, send console/log output plus bot_quota, bot_quota_mode and team-balance settings.

## 3. Verify the Level 3 sentry

First test with the default CS:S/HL2 floor-turret model. Confirm target acquisition, idle sweeping, rotation, teammate safety, minigun cadence, rocket launch/impact, health and cleanup. Do not set the TF2 model convar until the TF2 assets are copied into the CS:S content tree. As an Engineer, use !sentryrearm within range and confirm $300 is deducted and 40 shells / 8 rockets are restored.

## 4. Supply TF2 visual assets

The public TF2 source code is already available. To make visuals match, upload a small ZIP from the local TF2 installation containing:

- tf/models/bots/skeleton_sniper/
- tf/models/bots/skeleton_sniper_boss/ (optional)
- tf/models/buildables/
- tf/materials/models/bots/
- tf/materials/models/buildables/

Include companion .mdl, .vvd, .vtx and material/texture files. Do not upload the full game directory or commit Valve-owned binaries to GitHub. The repository will contain code, configs and an optional text manifest only.

## 5. Optional global market

The local market can operate entirely offline. A true cross-server market needs multiple participating servers and a separate aggregation endpoint that accepts anonymous weapon counters and serves a shared price table. Never put a private API token into public plugin config or GitHub.
