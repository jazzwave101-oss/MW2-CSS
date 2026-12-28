# Architecture

## SourcePawn gameplay plugin

The SourcePawn plugin owns player-facing gameplay through SourceMod: role/doctrine menus, kill progression, reward inventory, economy, bot decision logic, reinforcement scheduling, scripted props/projectiles, vehicles and the TF2-inspired Level 3 sentry controller.

The demand market is separated into scripting/mw2_economy.inc. It hooks the CS:S Counter-Strike forwards CS_OnGetWeaponPrice and CS_OnBuyCommand, maintains server-local purchase demand and persisted prices, and claims bought weapon entities to enforce the no-free-guns rule.

Managed bot decisions and the vehicle/sentry controllers remain in SourcePawn. Their entities are CS:S-supported players/props/projectiles, not imported TF2 game-DLL classes.

## Native Monster extension

A separate optional SourceMod C++ extension is intended for deeper native engine access and HL2 NPC work. The current monster.ext.dll probe only tests SourceMod extension loading and x64 ABI compatibility. It does not implement native NPC registration or AI.

## Runtime target

The current target is Counter-Strike: Source 64-bit on Windows, running as a listen server created from the in-game Create Server menu. The reported environment is SourceMod 1.13.0.7481 (x64 JIT) and Metamod:Source 2.0.0-dev+1411.

## Important boundaries

- Source 1 and Source 2 are different engine generations. CS2 binaries are not directly compatible with CS:S.
- TF2's public source is a behavioral reference, not a drop-in CS:S entity module.
- A TF2 model does not register tf_zombie or obj_sentrygun in CS:S.
- TF2 models/materials may need shader and attachment adaptation on the CS:S branch.
- Do not commit Valve game assets or untested DLLs.
- The optional native NPC extension remains separate and disabled until tested.
