# Monster NPC extension — Windows x64 port status

## Goal

Port the upstream NPCs-in-CS:S native extension to the user's Windows x64 Counter-Strike: Source listen server so the existing Doctrines reinforcement integration can create real `npc_zombie` and `npc_antlionguard` entities.

## Pinned inputs

- Upstream NPC extension: `mipek/npcs-in-css`, commit `d5e93565557839f31bf060eb24fb65d3898e8f44` (September 25, 2024).
- SourceMod: `b41188c7c`, including its SafetyHook submodule.
- AlliedModders CS:S SDK: commit `286b555929381b82adb0ccc9a1c793bde0e9e0bf`; includes Windows x64 import libraries under `lib/public/x64`.
- Metamod:Source headers: commit `7ec0f16948ab3a0910a98b4ac10e1c0e360d5339` (pre-KHook revision retaining the SourceHook headers required by upstream NPC source).

## Work done in this phase

- Adds a reproducible Windows 2022 / Visual Studio 2022 x64 build workflow.
- Pins Metamod to the pre-KHook revision that still ships `core/sourcehook/sh_list.h`, required by the original NPC source.
- Replaces the upstream custom IA-32 trampoline detours with SourceMod's SafetyHook-backed CDetour implementation.
- Replaces the old Linux/32-bit CMake compiler flags and link configuration with MSVC x64 and the CS:S SDK x64 libraries.
- Guards Linux-only `dladdr` / `dlopen` symbol resolution from the Windows build.
- Converts two 32-bit relative-call calculations to pointer-width-safe arithmetic.
- Fixes SourcePawn runtime pointer-key truncation in the custom NPC manager.
- Adds an MSVC x64 RTTI reader using image-relative RVAs and bounds-checked traversal of the Complete Object Locator and class hierarchy.
- Removes the upstream 32-bit `AI_TaskFailureCode_t` alias during the build so the SDK's pointer-sized `intp` definition is used on x64. This also avoids truncating string-backed task-failure values.
- Narrows the experimental build to the NPC reinforcement core by excluding legacy `CPropVehicle` / four-wheel vehicle physics sources and removing only the zombie/antlion vehicle-driver interaction branches. Vehicle entities and their special collision behavior are not part of this build yet.
- **Safety guard:** the experimental Windows x64 DLL intentionally refuses runtime startup until x64 gamedata is generated and validated. The old Windows gamedata patterns are x86 and must not be used on x64.

## Why a successful compile is not yet an NPC implementation

The 2024 upstream release provides a Linux `.so`. Its CMake file explicitly builds with `-m32` and has an unfinished non-Linux branch. Its existing Windows byte signatures and hard-coded offsets target the old 32-bit CS:S binary. A 64-bit DLL can compile and still crash if any function signature, vtable slot, structure layout, or global offset is wrong.

SourceMod's x64-safe detour backend solves the hook/trampoline architecture problem; it does not generate CS:S engine signatures automatically.

## Gamedata audit of the pinned upstream file

The pinned upstream CS:S gamedata contains 56 signature records and 571 offset records:

- All 56 signature records declare `library "server"`; the current signature pass therefore targets the matching CS:S `server.dll`.
- 53 signatures have legacy Windows byte patterns and 55 have Linux symbol names.
- 568 offsets have legacy Windows values and 533 have Linux values.
- The existing Windows byte-pattern signatures are IA-32 patterns and are not usable as x64 signatures.
- The numeric offset table is mixed: most entries are virtual-function slot indices, while a smaller subset are object-member displacements or instruction-relative offsets. Virtual slot indices are not pointer-sized byte offsets; they can remain the same across x86/x64 when the class declaration order is unchanged. Each class still needs to be checked against this exact binary. Object-member and instruction-relative offsets must be recalculated for x64.
- The pinned file has three signature records and three offset records with no Windows value even in the old file; resolve them or deliberately remove dependent code paths.

The user's supplied x64 `server.dll` is now available for rebuilding this table. Its CodeView record identifies the matching `server.pdb`, but the PDB itself was not available. The DLL can still be disassembled and inspected for RTTI/vtables; symbol names and source-line mappings will be less accessible. Keep the game DLL local and out of the repository and distributable artifact.

## Supplied CS:S server binary fingerprint

The user has now supplied the exact Windows x64 `server.dll`. It was inspected locally and deliberately not committed to this repository or packaged with the extension.

| Field | Value |
|---|---|
| PE format | PE32+ |
| Machine | AMD64 (`0x8664`) |
| File size | 7,888,536 bytes |
| PE timestamp | 2026-12-15 20:06:58 UTC |
| Image base | `0x180000000` |
| Image size | `0x8c0000` |
| SHA-256 | `5dd40ac953a64f7a865333c2d13d42b6c8b10123ff0cc9b0513e78aed67fad6c` |
| CodeView PDB GUID | `CCC4C509-93AE-470F-8E55-C1A9C2866D14` |
| CodeView PDB age | `44` |
| Embedded PDB path | `C:\\buildworker\\rel_multiplayer_win64\\build\\src\\game\\server\\Release_cstrike\\server.pdb` |

The matching PDB was not supplied. The GUID and age identify the exact PDB that would match this DLL, but they do not contain its symbols. The DLL is nevertheless usable for disassembly, RTTI/vtable investigation, and validating that any generated gamedata belongs to this exact build. A future gamedata generator should record and check the DLL SHA-256 and CodeView identity before allowing hooks to load.

## RTTI and virtual-table reconnaissance

The supplied binary retains MSVC RTTI, so the lack of a PDB does not prevent class-hierarchy or vftable discovery. The local bounds-checked scanner identified RTTI-backed vftable candidates for:

| Type | Primary vftable RVA | Candidate slots |
|---|---:|---:|
| `CBaseEntity` | `0x4A46E8` | 195 |
| `CAI_BaseNPC` | `0x47E3E0` | 580 |
| `CBaseAnimating` | `0x49E278` | 223 |
| `CBaseCombatCharacter` | `0x4A02E0` | 328 |
| `CBasePlayer` | `0x529AD0` | 463 |
| `CGameRules` | `0x4EC518` | 147 |
| `CSceneEntity` | `0x542168` | 242 |
| `CGameMovement` | `0x4EBA98` | 55 |
| `CBaseTrigger` | `0x567300` | 208 |
| `CBaseGrenade` | `0x4AB708` | 240 |

Slot counts are scanner-derived candidates based on contiguous executable pointers after the RTTI Complete Object Locator; they are useful bounds, not independent proof of every virtual method's identity. Secondary vftables also exist for multiple-inheritance subobjects.

The pinned CS:S SDK's `CGameRules` declaration order maps the upstream Windows gamedata's GameRules virtual indices to the current binary's primary table. Checked entries include `Damage_NoPhysicsForce=20`, `GetNextBestWeapon=28`, `ShouldCollide=29`, `GetViewVectors=31`, `IsSkillLevel=49`, `IsTeamplay=56`, `FlPlayerFallDamage=62`, `FPlayerCanTakeDamage=63`, `RadiusDamage=68`, `IsSpawnPointValid=76`, `DeathNotice=82`, `FAllowNPCs=119`, and `EndMultiplayerGame=120`. The current table's slot 119 points to RVA `0x49600`, whose function body returns boolean true; this is consistent with the `FAllowNPCs` hook. This validates the GameRules vtable-index subset, not the entire offset table.

The target entity names `npc_zombie` and `npc_antlionguard` were not found in the supplied server binary's strings or RTTI. The server does contain the general AI base types, including `CAI_BaseNPC`; the target NPC classes therefore need to be supplied and registered by the custom NPC extension rather than enabled as built-in CS:S entities.

## Next runtime-port milestone

Generate and validate x64 signatures, virtual offsets, and any required data offsets against the exact CS:S `server.dll` used by the listen server. The current upstream gamedata signature records all target the `server` module; only request another game binary if the source audit reveals a real cross-module dependency.

Once x64 gamedata and layout checks are validated, remove the intentional `SDK_OnLoad` refusal, then test in this order:

1. Extension load/unload without hooks.
2. Entity class registration and `CreateEntityByName` probes.
3. NPC spawn/precache and model/sound availability.
4. NPC think/AI scheduling, navigation and damage.
5. Team relationships and Doctrines reinforcement call-ins.

## Current status

This branch remains an experimental port/build track, not a working replacement for the Linux extension yet. Run #32 reached native C++ compilation and exposed three remaining source-rewrite issues. Commit `f3d9c6914649f6a87aafbfba49587d2281807e5e` fixes them: it includes the actual `tier1/stringpool.h` declaration for `CStringPool`, applies the multiline zombie vehicle-pruning replacement with the correct regex option, and calls the global MSVC math function `::atanf`. Windows x64 CI run #33 is testing those fixes. No successful AMD64 DLL artifact has been verified yet. The supplied server binary has been fingerprinted and its RTTI/vftables inspected; the next runtime milestone is rebuilding x64 signatures and data-member offsets while retaining only individually validated virtual-slot indices. The matching PDB was not supplied.
