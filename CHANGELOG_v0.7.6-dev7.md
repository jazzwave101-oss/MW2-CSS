# v0.7.6-dev7 — APC insertion, class reward redesign and team support

## APC deployment
- Spawn the APC 720 units above a verified landing point, then script its descent before ground-route movement begins.
- Shrink its route/collision hull to 68 × 52 × 52 units while retaining the scaled visual model and model-based damage hit registration.
- Set model/origin/angles before spawn to avoid transient creation at the world origin.
- This remains a scripted steering system, not native NextBot or navmesh pathfinding.

## VSAT and recon
- Replace radar/map spotting with team-filtered glow-sprite contact markers around enemy players.
- Standardize team VSAT and personal recon contact marks to four seconds.
- The effect is a client-filtered world-space locator approximation, not a TF2 silhouette shader; test visibility and behind-cover behaviour.

## Managed reinforcement loadouts
- Explicitly equip managed CS:S reinforcement bots with class kits and $16,000 instead of relying on bot purchasing:
  - SEAL: M4A1, USP, HE.
  - GIGN: configurable shield weapon (provisionally defaults to `weapon_elite` pending inspection of the mod archive), USP, flash.
  - GSG-9: MP5, USP, flash.
  - SAS: M3, USP, smoke.
  - Arctic: AWP, Deagle, flash.
  - Elite Crew: M249, Deagle, HE.
  - Combine assault wave: two MP5 soldiers and two M3 shotgun soldiers.
- The GIGN shield requires the separate Bulletproof Shield mod. The GameBanana page categorizes it as a Dual Elites weapon mod; the downloadable archive/API is not available for verification here, so the classname and bot integration remain provisional. `weapon_elite` is the current configurable default assumption, not a verified mod classname. The project does not bundle it.

## CT Conventional changes
- SEAL (Urban skin): Assault APC, Precision Airstrike, Attack Helicopter, SEAL M4A1 reinforcement team.
- SAS: Hunter-Killer area strike, High-Precision Strike, Level 3 sentry deployment, SAS shotgun reinforcement team.
- GIGN (GIGN skin): Medical Field, Combat Stim, Team Overheal, GIGN Shield reinforcement team.
- Engineer: second Conventional reward becomes three-second Tactical Invisibility.
- Phoenix: Tactical C4 Distribution, War Machine, CT Primary Ammo Blackout, 1000-HP Antlion Guardian configuration.
- Pyro ignition durations extended by approximately two seconds.

## T Support redesign
- Arctic Support adopts a fireproof/full-armor tier, Light Weight, permanent +20% movement/+20% damage reduction at tier 3, and Alien Invasion at tier 4.
- Guerilla Support adopts full grenade inventory, stronger/larger explosive shells, 150 HP plus body-shot-equivalent headshot protection without bonus armor, and a seven-payload explosive dropship volley at tier 4.
- Engineer Support gains a free Sentry Beacon action from tier 1 (45-second cooldown).
- Phoenix Support gains headshot immunity at tier 3 and a single mid-air extra jump at tier 4.
- SAS Support rifle bonuses now include assault rifles, auto-snipers, AWP and Scout. Its tier 4 helicopter support patrols for 90 seconds with a 180-second cooldown.

## New optional HL2 asset cvars
- `sm_cssmw2_model_dropship`
- `sm_cssmw2_model_explosive_barrel`
- `sm_cssmw2_model_combine_smg_soldier`
- `sm_cssmw2_model_combine_shotgun_soldier`

These model assets are not part of the supplied TF2 buildables package. Missing models use fallbacks where available. Combine reinforcement actors are ordinary CS:S bots with custom weapons/models, not native HL2 NPCs.

## Platform limitations and validation
- The Antlion Guardian and Zombie Swarm still depend on the NPCs-in-CS:S extension, which is Linux-only in the current project documentation and unavailable in the user's Windows x64 setup.
- Phoenix Tactical C4 Distribution gives connected living Terrorists `weapon_c4` immediately and connected dead Terrorists one on their next spawn in the same round. Whether the mode allows multiple carriers to plant separate sites remains subject to native CS:S bomb rules and needs live verification.
- GitHub Actions run #86 compiled this exact PR head with SourceMod 1.13.0.7481: 0 errors and 252 warnings. The latest dev7 source also adds first-person tactical C4 distribution for dead Terrorists on their next spawn, an optional Combine Gunship engine-loop sound for the Dropship, an aircraft visual fallback for SAS Helicopter Support, and explicit primary-weapon selection for reinforcement bots. Compilation does not verify gameplay; a Windows x64 live test is still required. Test APC landing/collision, marker visibility, bot weapons, shield dependency, dropship, barrel payloads, C4 distribution, and both teams in the Windows x64 listen server.
