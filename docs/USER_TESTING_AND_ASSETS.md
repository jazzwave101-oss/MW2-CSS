# How to test v0.7.4 on the Windows x64 CS:S listen server

v0.7.4-dev1 restores native CS:S weapon/economy behavior and adds a native-radar VSAT path. The SourcePawn source is compile-verified by CI run #52324031315 (0 errors, 208 warnings); runtime behavior remains experimental until the checks below pass in the target listen server.

## 1. Install and clean old market settings

1. Back up `addons/sourcemod/plugins/css_mw2_doctrines.smx` and `cfg/sourcemod/css_mw2_doctrines.cfg`.
2. Replace the plugin with the v0.7.4 build and update the config to the supplied v0.7.4 version.
3. Remove old `sm_cssmw2_market_*`, `sm_cssmw2_sentry3_rearm_cost` and `sm_cssmw2_dispenser_deploy_cost` lines from any existing config; those cvars are no longer registered.
4. The plugin no longer reads or writes `addons/sourcemod/data/cssmw2_market.kv`; that stale data file may be deleted.
5. Starting money now comes only from native CS:S `mp_startmoney`. Check that cvar if the balance still starts at an unexpected value.

## 2. Native player weapons and pickups

1. Join either team and allow the normal CS:S spawn loadout to appear.
2. Choose a role with `!class`, then select a doctrine. Confirm the plugin does not remove or grant primary weapons, sidearms, grenades, armor or a defuse kit.
3. Confirm CT USP / T Glock, knife and objective equipment behave as normal for the selected team.
4. Drop a weapon, fill its inventory slot, then pick up another weapon. Confirm native CS:S replacement/pickup rules apply; the plugin must not block it.
5. Use the normal CS:S buy-menu key (`B` by default) in a buy zone during buy time. Confirm the standard CS:S menu and prices are controlled by the game.

## 3. Native bot weapon selection, progression and bot AI

1. Set up ordinary quota bots on both teams, plus a managed reinforcement call-in.
2. Observe several rounds and confirm the plugin no longer forces M4A1/MP5/AWP class loadouts. Weapon variety is controlled by native CS:S bot profiles and bot settings.
3. Confirm bots do not get stuck with only a knife after native bot spawn/buy logic completes.
4. Run `!mw2_botdiag`; inspect alive count, missing primary count, role mapping and doctrine state in chat/console.
5. As a human with Conventional doctrine, kill an opposing bot and run `!loadout`; progress should rise by one. At the configured threshold (3 by default), reward stock should increase. As Support, confirm War Credits increase.
6. Let ordinary bots fight opponents. Confirm they gain progress and automatically use their role-aware reward/Support actions after unlocking them.

## 4. Orbital VSAT radar

1. Use a Conventional recon sweep reward (Soldier, Sniper or Scout), or a Support Sniper/Scout hit-tag ability.
2. During the 10-second sweep, opposing player positions should appear through CS:S's native radar, not as repeated chat lines with names and distances.
3. Verify your team's opponents are revealed and that spotted contacts stop being forced after the timer expires.
4. Check ordinary native radar spotting before/after VSAT to confirm the reveal does not remain permanently.
5. If startup logs report a missing radar player-spot property or missing `cs_player_manager` hook, save the console output; radar behavior needs build-specific diagnosis.

## 5. Free Engineer abilities and structures

1. As Engineer, open `!ks` in either doctrine and activate team ammo. It should be free, replenish living teammates and start a 60-second per-Engineer cooldown.
2. Confirm non-Engineers cannot activate `!ks ammo` / `!ammo`.
3. Deploy the Level 3 dispenser. It should be free, retain the 45-second cooldown, and service nearby teammates.
4. Hit an allied Level 3 sentry with a friendly bullet or knife. It should repair/rearm without money; the service throttle still applies.

## 6. Support Sniper rifle damage

1. Select Support Sniper and earn the appropriate Support tier.
2. Compare damage with M4A1/AK-47/AUG/SG552/FAMAS/Galil/G3SG1/SG550.
3. Confirm the bonus does not apply to AWP or Scout.
4. Check different armor and hitgroups; record observed damage for tuning.

## 7. Preserved feature regression tests

- Conventional and Support doctrine menus still open with `!ks` / `!perks`.
- Conventional stock and Support War Credits still persist through rounds; deaths still halve kill progress.
- Scout War Machine fires five shells with M1 and returns normal fire after depletion.
- Sentry animation/aim, dispenser service, APC/aircraft assets and managed reinforcement lifetimes remain functional.
- Keep the v0.7.4 PR in draft until native weapon, radar and progression behavior has been exercised in the listen server.
