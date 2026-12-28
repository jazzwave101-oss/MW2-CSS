# Architecture

## Two deliberately separate layers

### SourcePawn gameplay plugin

The SourcePawn plugin owns player-facing gameplay that can be implemented through SourceMod: role/doctrine menus, kill progression, reward inventory, economy, bot decision logic, reinforcement scheduling, scripted props/projectiles, vehicle pursuit and configuration.

The demand market is separated into `scripting/mw2_economy.inc` and included by `css_mw2_doctrines.sp`. It owns the native CS:S money account, server-wide weapon demand, purchase menus, ammo resupply and entity-reference based pickup enforcement.

Managed bot decisions and the vehicle pursuit adapter remain in SourcePawn. The APC and bombers use CS:S-supported prop entities and scripted movement; they are not native TF2 entities.

### Native Monster extension

A separate optional SourceMod C++ extension is intended to host functionality that needs deeper native engine access for HL2 NPCs. It must not become a hard dependency for ordinary gameplay until its Windows x64 ABI, gamedata, signatures, detours and cleanup behavior are verified.

The current `monster.ext.dll` probe only tests SourceMod extension loading and x64 ABI compatibility. It does not yet implement native NPC registration or AI.

## Runtime target

The current target is Counter-Strike: Source 64-bit on Windows, running as a listen server created from the in-game Create Server menu. The reported environment is SourceMod 1.13.0.7481 (x64 JIT) and Metamod:Source 2.0.0-dev+1411. Reconfirm the actual process and loaded runtime before native engine work.

## Important boundaries

- Source 1 and Source 2 are different engine generations. CS2 server code and binary extensions are not directly reusable in CS:S.
- A SourcePawn prop/model is not automatically a full NPC with AI, navigation, schedules, damage rules and relationships.
- TF2 assets require correct companion files, materials, sounds and client download configuration. Do not redistribute Valve-owned game content in this repository.
- CS:S does not automatically contain TF2's native Skeleton entity class. The current vehicle logic is a behavior-inspired SourcePawn recreation only.
- The optional NPC extension remains disabled by default until tested.
