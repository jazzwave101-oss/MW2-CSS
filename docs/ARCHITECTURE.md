# Architecture

## Two deliberately separate layers

### SourcePawn gameplay plugin
Owns player-facing systems that can be implemented safely through SourceMod: role/doctrine menus, kill progression, reward inventory, economy, bot decision logic, reinforcement scheduling, scripted props/projectiles, and configuration.

### Native Monster extension
A separate optional SourceMod C++ extension intended to host functionality that needs native engine access for HL2 NPCs. It must not become a hard dependency for ordinary gameplay until its Windows x64 ABI, gamedata, signatures, detours and cleanup behavior are verified.

## Runtime target

The current target is Counter-Strike: Source 64-bit on Windows, running as a listen server created from the in-game Create Server menu. The user's reported server environment is SourceMod 1.13.0.7481 (x64 JIT) and Metamod:Source 2.0.0-dev+1411. Verify the actual process and loaded runtime again before native engine work.

## Important boundaries

- Source 1 and Source 2 are different engine generations. CS2 server code and binary extensions are not directly reusable in CS:S.
- A SourcePawn prop/model is not automatically a full NPC with AI, navigation, schedules, damage rules and relationships.
- Imported TF2 assets require correct companion files, materials, sounds and client download configuration. Do not redistribute Valve-owned game content in this repository.
- The optional NPC extension remains disabled by default until tested.
