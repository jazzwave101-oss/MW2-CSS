# Windows x64 Monster extension — integration status

Last checked: 2026-12-29

## Decision

**Do not install the current candidate on the primary CS:S listen server yet.**

The file `monster-ext-win64-compile-only.zip` contains a PE32+ AMD64 `monster.ext.dll` (x86-64 Windows DLL). That proves it was built as a 64-bit Windows module. It does not prove that it can attach to the current CS:S x64 server, find the correct engine functions, initialize its entity system, or run NPC AI.

The DLL contains an explicit diagnostic string:

> Monster Windows x64 port is compile-only: validated CS:S x64 gamedata is not available yet.

The inspected archive contains only the DLL. It does not contain the source used to build that binary, matching gamedata, `monster_core.smx`, HL2 scripts, skill configuration, downloads manifest, or the model/material/sound payloads.

## What is already integrated in MW2

The SourcePawn plugin already has an optional real-NPC path. It is guarded by:

```cfg
sm_cssmw2_hl2npc_enabled "0"
```

The current classes are:

| Existing reward | Entity classname | Quantity | Configured health |
|---|---|---:|---:|
| Scout / Phoenix reward | `npc_antlionguard` | 1 | 1000 HP |
| Demoman / Guerilla reward | `npc_zombie` | 15 | 300 HP each |

The implementation already:
- probes a class with `CreateEntityByName` before consuming a reward;
- creates the NPC through the standard Source entity factory;
- sets origin, angles, target name, health and relationship keyvalues;
- dispatches and activates the entity;
- reapplies team relationships through the `SetRelationship` input;
- tracks NPCs by EntRef, enforces an active-NPC limit, supports timed expiry and removes managed entities during cleanup;
- refunds reward stock if the call-in cannot be assembled.

The integration deliberately does **not** call a custom Monster SourcePawn native. In upstream Monster, NPC classes are registered as native Source entity classnames (for example, `LINK_ENTITY_TO_CUSTOM_CLASS(npc_zombie, ...)` and `LINK_ENTITY_TO_CUSTOM_CLASS(npc_antlionguard, ...)`). Standard `CreateEntityByName` / `DispatchSpawn` is the natural bridge. The SourcePawn path is therefore already structured for Monster once those class factories really exist in the running engine.

The current class probe only proves that the entity factory can create an instance. It does not prove the NPC spawns correctly, gets the right AI schedules, downloads all assets, attacks CT only, or survives cleanup correctly.

## Why the new DLL is not ready

The currently published upstream `monster.cstrike.games.txt` gamedata has `windows` and `linux` OS sections but no `windows64` section. The upstream extension source also chooses `windows` signatures for Windows and `linux` signatures for Linux; it does not add a dedicated Windows x64 signature path.

A 64-bit compiler can produce a valid AMD64 DLL while its embedded offsets, signatures and detours still target a different binary layout. Monster performs substantial engine hooking and detouring, so incorrect gamedata can prevent load or crash the server.

Upstream references:
- Repository: https://github.com/mipek/npcs-in-css
- Gamedata: https://github.com/mipek/npcs-in-css/blob/master/_game_server_files/gamedata/monster/monster.cstrike.games.txt
- Extension source: https://github.com/mipek/npcs-in-css/blob/master/extension.cpp
- Core SourcePawn plugin: https://github.com/mipek/npcs-in-css/blob/master/_game_server_files/scripting/monster_core.sp
- Support / installation thread: https://forums.alliedmods.net/showthread.php?t=306169

## Full dependency set needed

A usable installation is not just the DLL. The upstream project also supplies or expects:
- `monster.ext.dll` built for the exact Windows x64 CS:S architecture and server branch;
- architecture/build-matched Monster gamedata for every required signature, offset and detour;
- `monster_core.smx` (the helper that precaches NPC models and registers asset downloads);
- `configs/monster/downloads.txt`;
- the HL2 scripts / sound script files and skill configuration;
- NPC models, companion VVD/VTX/PHY files, materials, sounds and sprites;
- any map / Stripper configuration required by the selected NPC classes.

The `monster_core.smx` helper source also contains a player respawn-on-death feature. Review and disable that behavior if it conflicts with the MW2 mode before using it. Its model precaching and downloads logic is still relevant.

## What can be added after the x64 backend works

The Monster project contains source for more than the two classes currently used by MW2. Potential additions include real Combine soldiers / Metropolice, fast and poison zombies, headcrabs, antlions, manhacks, rollermines, scanners, Vortigaunts, floor/ceiling turrets and larger NPCs such as Striders. Each one needs its own spawn rules, required assets, AI / team disposition checks, lifecycle handling and performance limits. The presence of a class in upstream source is not proof that it works in the compile-only DLL.

A sensible expansion order is:
1. Make the existing Antlion Guard spawn and behave correctly.
2. Make one classic zombie spawn and attack CT while leaving T alone.
3. Restore the existing 15-zombie wave with staggered spawns and entity caps.
4. Add Combine infantry as actual NPC reinforcement options, replacing or complementing the current ordinary CS:S bot drops.
5. Add specialist NPC call-ins (manhack, rollermine, scanner, Vortigaunt, turret) one at a time.
6. Attempt large boss / vehicle NPCs only after their AI, collision and performance behavior are stable.

## Required validation sequence

Use a full backup or separate CS:S test installation, not the main listen server.

1. Confirm the exact running server binary is Windows x64 and record its hash / build.
2. Build the native extension with gamedata specifically validated against that binary. Do not transplant 32-bit `windows` offsets/signatures into a `windows64` block.
3. Start the test server and confirm the extension and companion SourceMod plugins load without gamedata, signature, detour or interface errors.
4. Run `sm_mw2_npcdiag`; both `AntlionGuard` and `Zombie` should report available.
5. Spawn one NPC at a time. Confirm its model, animations, navigation, attacks, sounds, collision and damage handling.
6. Verify NPCs recognize CT as hostile and T as allied/neutral. Test late joins and team changes.
7. Verify configured health, deaths, timed expiry, reward refunds, round transitions and map/plugin cleanup.
8. Only then set `sm_cssmw2_hl2npc_enabled 1`.

## Current code change

MW2's existing NPC bridge has been clarified as a Monster entity-factory integration and its diagnostics now log class availability. The cvar remains off by default. No unvalidated native binary is bundled or loaded by the gameplay plugin.
