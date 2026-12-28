# How to test v0.7.3 on the Windows x64 CS:S listen server

GitHub Actions run #39 compiled v0.7.3 with SourceMod 1.13.0-git7481: 0 errors and 229 warnings. The build includes the `css_mw2_model_downloads.txt` manifest. Runtime tests are still pending.

## 1. Native CS:S buy HUD and dynamic prices

1. Back up `addons/sourcemod/plugins/css_mw2_doctrines.smx`, `cfg/sourcemod/css_mw2_doctrines.cfg` and `addons/sourcemod/data/cssmw2_market.kv` if it exists.
2. Install the v0.7.3 plugin/config.
3. Join a buy zone during buy time and use `!buy` or the normal CS:S buy key.
4. Check the price labels for an M4A1, AWP, pistol and grenade. Buy one item and verify the cash deduction.
5. Finish the round and check whether the locally adjusted prices change for the next round. Change map and verify the data file persists.

`!buy` delegates to the native CS:S `buymenu`; the plugin no longer draws a custom shop menu. The price integration is separate from the menu-opening command. A custom `.res` is not expected to be required just to open the stock buy HUD. If the native HUD opens but its displayed prices remain unchanged, send a screenshot and the relevant buy-menu resource file(s) so the VGUI display path can be checked.

## 2. Shared doctrine menu and team ammo

1. Select a normal CS:S skin and choose Conventional or Support.
2. Use `!ks`. Both doctrine versions should include a `TEAM AMMO RESUPPLY` option.
3. Select it while alive with teammates who have purchased guns. It should top up reserve ammo for every living teammate on your team and charge the activator $350 once.
4. Test the legacy `!ammo` command; it should invoke the same team-wide resupply.
5. Confirm the action does not charge cash if no reserve ammo can be supplied.

## 3. Scout War Machine M1 control

1. Use a Conventional Scout and unlock/activate the War Machine reward (Scout slot 3).
2. Aim at a visible ground surface and hold M1.
3. Confirm five explosive shells fire, with approximately 0.65 seconds between shots.
4. Confirm ordinary primary fire is suppressed while the War Machine has ammunition, and resumes when all shells are spent.
5. Test releasing M1, aiming at sky/invalid points, death and respawn.

## 4. TF2 Level 3 sentry model and service

1. Copy the extracted `models/buildables/` files to `cstrike/models/buildables/`.
2. Copy the supplied VMT files to `cstrike/materials/models/buildables/`.
3. Start a fresh map. The plugin selects `models/buildables/sentry3.mdl` when present; otherwise it falls back to the HL2 floor turret.
4. Deploy a Level 3 sentry. Check base orientation, turret aim pitch/yaw, idle search, `fire` animation, `fire_rocket` animation, target filtering, health and expiry.
5. Hit the allied sentry with bullets and with your knife. Each accepted service hit should restore up to 40 shells, 8 rockets and 45 HP (capped at 216) for $300, with a short service cooldown.
6. Ask an enemy to shoot the sentry and verify that enemy damage still destroys it.

The supplied model archive includes `sentry3.mdl`, `.vvd`, `.dx90.vtx` and `.phy` companions, and `sentry3_rockets.mdl` with its companions. The model's compiled data contains `idle_off`, `fire`, `fire_rocket` sequences and `aim_pitch` / `aim_yaw` pose parameters. The controller now requests those sequences and sets those pose parameters. Live testing is still required to confirm the CS:S prop animation path behaves correctly.

## 5. Engineer dispenser

1. Use an Engineer and open `!ks`.
2. Select `Deploy LEVEL 3 DISPENSER`. It costs $1,200 and has a 45-second deployment cooldown; an Engineer can have only one active dispenser at a time.
3. Aim at visible floor geometry before selecting the menu entry.
4. Stand near the dispenser with damaged health, low armor and a purchased weapon. Confirm it restores 8 HP/sec, 4 armor/sec and reserve ammo once per second to living teammates within 320 units.
5. Verify teammate-only support, 300 HP, 180-second lifetime and enemy bullet destruction.

## 6. Skin/loadout and help regression tests

- Confirm default primary, sidearm and grenade slots are stripped after role detection, including before doctrine selection.
- Change to another standard player skin and use `!class`; old firearms/grenades should be removed and doctrine selection should reset.
- `!help` should show command actions, not keybind suggestions. `!kshelp` remains a help alias.
- `!ks 1-4` should continue selecting Conventional rewards or Support tiers.

## 7. TF2 buildables assets supplied so far

The two uploaded RARs are complementary:

- Model RAR: `sentry3.mdl`, `sentry3.vvd`, `sentry3.dx90.vtx`, `sentry3.phy`, `sentry3_rockets.*`, `dispenser_lvl3.*`, plus other buildable models.
- Material RAR: 60 VMT definitions.

**Outstanding: VTF texture images.** The material RAR contains VMT definitions but no `.vtf` textures. The sentry3 VMTs refer to at least:

- `materials/models/buildables/sentry3/Sentry3.vtf`
- `materials/models/buildables/sentry3/Sentry3_normal.vtf`
- `materials/models/buildables/sentry3/Sentry3_blue.vtf`
- `materials/models/buildables/sentry3/4rockets.vtf`
- `materials/models/buildables/sentry1/Sentry1_lightwarp.vtf`

The dispenser VMTs also refer to base, blue, phong-mask, screen and upgrade textures under `materials/models/buildables/dispenser/`. Please supply the `materials/models/buildables/` VTF tree from your TF2 installation (at minimum the sentry3 and dispenser texture files above). The current archives already cover the model/companion and VMT portions; there is no need to re-upload those.

Do not upload the entire TF2 installation or commit Valve-owned binaries to GitHub. Keep these assets local to the test server.

## 8. Existing scripted vehicle support

The APC, Helicopter and Gunship call-ins are existing scripted managed assets. They can be reskinned separately; no Skeleton NPC implementation is required for this vehicle-support path.
