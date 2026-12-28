# How to help test and extend v0.7.2

The v0.7.1 base and v0.7.2 command/help/loadout changes are compile-verified. GitHub Actions run #27 passed with 0 errors and 220 warnings; runtime evidence from the actual Windows x64 CS:S listen server is still pending.

## 1. Verify the native buy HUD

1. Back up css_mw2_doctrines.smx, cfg/sourcemod/css_mw2_doctrines.cfg and addons/sourcemod/data/cssmw2_market.kv (if present).
2. Install the current branch build and config.
3. Start a new map, join a buy zone and open the normal CS:S buy menu.
4. Check the prices displayed for an M4A1, AWP, pistol and grenade.
5. Buy one item, finish the round and check its price at the next round.
6. Change map and check whether the market table persists.

Please send a screenshot of the buy menu, the cash balance before/after a purchase, the data/cssmw2_market.kv file after a round or two, and any SourceMod error-log entries. The custom !buy menu should show the same price table.

## 2. Verify live-round reinforcements

During an active round, call a reinforcement reward. Confirm that the bot joins the intended team, spawns before the round ends, receives its role/doctrine and purchased weapons once, fights during the live round, remains for its three-minute lifetime and survives a round transition.

If it remains dead or joins the wrong team, send console/log output plus bot_quota, bot_quota_mode and team-balance settings.

## 3. Verify the unified command menu and weapon stripping

1. Join with a standard CS:S skin and use `!class` if automatic role detection does not run.
2. Before choosing a doctrine, confirm that the default primary, sidearm and grenades have been stripped. The standard knife and objective C4 remain utility exceptions.
3. Choose Conventional, then use `!ks`: it should open the Conventional reward menu. `!ks 1` through `!ks 4` should select the corresponding stocked reward.
4. Choose Support, then use `!ks`: it should open the Support perk menu. `!perks` should open the same menu; `!ks 1` through `!ks 4` should show/activate the corresponding unlocked tier.
5. Change to another standard player skin and use `!class`; the role should reset, stock weapons should be removed, and the doctrine should be selected again.
6. Open `!help` and confirm the bind examples are the first page. Enter the bind lines in the **client console**, not the server console. They are examples and can be changed to keys you prefer.

Suggested bindings shown by `!help`:
- `bind "MOUSE4" "sm_ks"`
- `bind "MOUSE5" "sm_loadout"`
- `bind "F6" "sm_buy"`
- `bind "F7" "sm_ammo"`
- `bind "F8" "sm_warfire"`
- `bind "F9" "sm_sentryrearm"`
- `bind "F10" "sm_kshelp"`

## 3. Verify the Level 3 sentry

First test with the default CS:S/HL2 floor-turret model. Confirm target acquisition, idle sweeping, rotation, teammate safety, minigun cadence, rocket launch/impact, health and cleanup. Do not set the TF2 model convar until the TF2 assets are copied into the CS:S content tree. As an Engineer, use !sentryrearm within range and confirm $300 is deducted and 40 shells / 8 rockets are restored.

## 5. Supply the TF2 Level 3 sentry visual

The current sentry controller still defaults to the CS:S/HL2 floor turret. The plugin does **not** contain the TF2 `sentry3.mdl` or its materials. From your local TF2 installation's `tf` directory, upload a ZIP containing:

- `models/buildables/sentry3.mdl`
- All matching `sentry3.*` companion files: `.vvd`, `.dx80.vtx`, `.dx90.vtx`, `.sw.vtx`, and any `.phy` or `.ani` files present.
- `models/buildables/sentry3_rockets.*` companion files if present.
- The full `materials/models/buildables/` directory (VMT material definitions and VTF textures).

Do not upload the full TF2 installation or commit Valve-owned binaries to GitHub. The compiled model contains its sequence/animation metadata; any external animation companion files must be included too. After inspection, the model can be enabled locally with `sm_cssmw2_model_sentry "models/buildables/sentry3.mdl"`. Its turret-head pose parameters and muzzle/rocket attachments still need explicit CS:S controller wiring; simply changing the model path does not automatically reproduce TF2 animation behavior.

The existing APC, Helicopter and Gunship call-ins are already scripted managed assets. We can keep those systems and reskin their configured model paths separately; there is no need to add Skeleton NPCs for this.

## 6. Optional global market



The local market can operate entirely offline. A true cross-server market needs multiple participating servers and a separate aggregation endpoint that accepts anonymous weapon counters and serves a shared price table. Never put a private API token into public plugin config or GitHub.
