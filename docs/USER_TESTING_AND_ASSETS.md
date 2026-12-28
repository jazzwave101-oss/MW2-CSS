# How to test v0.7.3 on the Windows x64 CS:S listen server

GitHub Actions run #47 compiled v0.7.3-dev3 with SourceMod 1.13.0-git7481: 0 errors and 231 warnings. Runtime tests are still pending.

## 1. Native CS:S buy HUD and dynamic prices

1. Back up `addons/sourcemod/plugins/css_mw2_doctrines.smx`, `cfg/sourcemod/css_mw2_doctrines.cfg` and `addons/sourcemod/data/cssmw2_market.kv` if it exists.
2. Install the v0.7.3 plugin/config.
3. Join a buy zone during buy time and use `!buy` or the normal CS:S buy key.
4. Check the price labels for an M4A1, AWP, pistol and grenade. Buy one item and verify the cash deduction.
5. Finish the round and check whether the locally adjusted prices change for the next round. Change map and verify the data file persists.

`!buy` delegates to the native CS:S `buymenu`; the plugin no longer draws a custom shop menu. The price integration is separate from the menu-opening command. A custom `.res` is not expected to be required just to open the stock buy HUD. If the native HUD opens but its displayed prices remain unchanged, send a screenshot and the relevant buy-menu resource file(s) so the VGUI display path can be checked.

## 2. Engineer-only team ammo

1. Select an Engineer skin and choose either Conventional or Support.
2. Use `!ks`. The Engineer should see `ENGINEER TEAM AMMO`; non-Engineer classes should not see the option.
3. As Engineer, select it while alive with teammates who have purchased guns. It should top up reserve ammo for every living teammate on your team and charge the Engineer $350 once.
4. Test `!ks ammo` and `!ammo` as Engineer; both should work. Test the same commands as another role; they must be rejected without charge.
5. Confirm the action does not charge cash if no reserve ammo can be supplied.
6. In Support doctrine, verify the existing Engineer tier-3 Portable Supply still works separately on its cooldown.

## 3. Ordinary bot weapons, progression and killstreak AI

1. Set up ordinary CS:S quota bots on both teams (not just MW2 reinforcement call-ins).
2. Let them spawn and inspect a mix of CT and T bots. Each living bot should have a primary firearm, a team starter pistol or role sidearm, and its knife. No ordinary bot should be left with only a knife.
3. Run `!mw2_botdiag`. The chat summary should show `missing primary=0`, `unmapped role=0` and `no doctrine=0`; the server console/log should contain a per-bot role, doctrine, primary/secondary entity, kill progress and Conventional stock snapshot.
4. As a human player with Conventional doctrine, kill an ordinary opposing bot and run `!loadout`. Kill progress should increase by one. At the first configured threshold (3 kills by default), a reward should be added to stock. Repeat as Support and confirm War Credits increase.
5. Let ordinary bots fight opposing players/bots. Their kills should award their own progression. Conventional bots should automatically activate an available reward after unlocking it; Support bots should use their role ability after reaching the relevant credit tier.
6. Check the server console/log for `Bot <name> activated Conventional reward slot` or `Bot <name> activated Support ability`. The AI intentionally does not use slot 4, which creates another reinforcement squad.

## 4. Scout War Machine M1 control

1. Use a Conventional Scout and unlock/activate the War Machine reward (Scout slot 3).
2. Aim at a visible ground surface and hold M1.
3. Confirm five explosive shells fire, with approximately 0.65 seconds between shots.
4. Confirm ordinary primary fire is suppressed while the War Machine has ammunition, and resumes when all shells are spent.
5. Test releasing M1, aiming at sky/invalid points, death and respawn.

## 5. TF2 Level 3 sentry model and service

1. Copy the extracted `models/buildables/` files to `cstrike/models/buildables/`.
2. Copy the supplied VMT files to `cstrike/materials/models/buildables/`.
3. Start a fresh map. The plugin selects `models/buildables/sentry3.mdl` when present; otherwise it falls back to the HL2 floor turret.
4. Deploy a Level 3 sentry. Check base orientation, turret aim pitch/yaw, idle search, `fire` animation, `fire_rocket` animation, target filtering, health and expiry.
5. Hit the allied sentry with bullets and with your knife. Each accepted service hit should restore up to 40 shells, 8 rockets and 45 HP (capped at 216) for $300, with a short service cooldown.
6. Ask an enemy to shoot the sentry and verify that enemy damage still destroys it.

The supplied model archive includes `sentry3.mdl`, `.vvd`, `.dx90.vtx` and `.phy` companions, and `sentry3_rockets.mdl` with its companions. The model's compiled data contains `idle_off`, `fire`, `fire_rocket` sequences and `aim_pitch` / `aim_yaw` pose parameters. The controller now requests those sequences and sets those pose parameters. Live testing is still required to confirm the CS:S prop animation path behaves correctly.

## 6. Engineer dispenser

1. Use an Engineer and open `!ks`.
2. Select `Deploy LEVEL 3 DISPENSER`. It costs $1,200 and has a 45-second deployment cooldown; an Engineer can have only one active dispenser at a time.
3. Aim at visible floor geometry before selecting the menu entry.
4. Stand near the dispenser with damaged health, low armor and a purchased weapon. Confirm it restores 8 HP/sec, 4 armor/sec and reserve ammo once per second to living teammates within 320 units.
5. Verify teammate-only support, 300 HP, 180-second lifetime and enemy bullet destruction.

## 7. Skin/loadout and help regression tests

- Confirm default primary weapons and grenades are stripped after role detection, including before doctrine selection.
- Confirm the native CT USP / T Glock starter pistol remains usable and does not trigger the market's unpurchased-weapon guard.
- Buy a different sidearm; confirm it replaces the starter pistol and the purchase is charged/tracked once.
- Confirm class/role selection does not grant an assault suit, CT defuse kit, primary firearm or grenade.
- Change to another standard player skin and use `!class`; old purchased firearms/grenades should be removed and doctrine selection should reset.
- `!help` should show command actions, not keybind suggestions. `!kshelp` remains a help alias.
- `!ks 1-4` should continue selecting Conventional rewards or Support tiers.

## 8. TF2 buildables assets supplied so far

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

## 9. Existing scripted vehicle support

The APC, Helicopter and Gunship call-ins are existing scripted managed assets. They can be reskinned separately; no Skeleton NPC implementation is required for this vehicle-support path.
