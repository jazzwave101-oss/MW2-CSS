# v0.7.5-dev2 development changelog

## Convoy
- Increased default APC convoy health from 650 to 10,000 HP; configurable maximum is now 50,000 HP.
- Increased turret acquisition and pursuit range from 1,250 to 3,000 units.
- Reduced APC initial attack delay to 0.08 seconds, attack cadence to 0.12 seconds, and target scan interval to 0.10 seconds.
- Existing convoy movement, spawn placement and recovery behavior are unchanged.

## Recon and Support
- Recon Tagging now marks enemies after damaging hits from any weapon.
- Heavy Armor Cache affects the caller and every connected teammate, regardless of distance. It grants full armor, up to +20 HP to living players, and 25% damage reduction until each recipient's next death. Teammates who are dead when the cache is called receive the protection/armor when they next spawn.
- Fat Scout Heavy Armor (Support Heavy tier 3) gives 150 HP and full armor. A TraceAttack hook removes the headshot multiplier so head hits deal body-shot base damage.
- Fat Scout explosive rounds (Support Heavy tier 2+) now work with all firearms, excluding knives, grenades and C4.

## Suppressive Barrage
- Replaced Heavy Conventional slot 1's explosive bomber payload with an aerial smoke-and-flash barrage: 24 smoke puffs and flash effects on opposing players in the strike area.
- The barrage causes no HE/explosive damage. It still uses the helicopter fly-by when the model is installed, with a direct-effect fallback when it is not.

## Validation
- Build status is pending the SourceMod 1.13.0-git7481 GitHub Actions compile.
- Not live-game-tested yet: APC durability/fire timing, headshot scaling, flash effects, smoke visuals and weapon-by-weapon explosive-round coverage require Windows x64 CS:S testing.
