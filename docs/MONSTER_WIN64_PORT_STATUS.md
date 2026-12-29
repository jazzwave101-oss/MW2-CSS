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
- The existing Windows byte patterns and offsets belong to the old x86 build. They are reference material only and must not be copied into the x64 gamedata.
- Three signatures and three offsets have no Windows value even in the old file; their x64 equivalents must be resolved or their dependent code paths deliberately removed.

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

## Next runtime-port milestone

Generate and validate x64 signatures, virtual offsets, and any required data offsets against the exact CS:S `server.dll` used by the listen server. The current upstream gamedata signature records all target the `server` module; only request another game binary if the source audit reveals a real cross-module dependency.

Once x64 gamedata and layout checks are validated, remove the intentional `SDK_OnLoad` refusal, then test in this order:

1. Extension load/unload without hooks.
2. Entity class registration and `CreateEntityByName` probes.
3. NPC spawn/precache and model/sound availability.
4. NPC think/AI scheduling, navigation and damage.
5. Team relationships and Doctrines reinforcement call-ins.

## Current status

This branch remains an experimental port/build track, not a working replacement for the Linux extension yet. The latest completed compile reached native C++ translation units and exposed incompatibilities in the old vehicle subsystem and several 32-bit API assumptions. The build script now omits vehicle-only sources, removes their optional zombie/antlion vehicle branches, and patches the remaining x64 iterator, scanner-string, and SourceMod API mismatches. A fresh Windows x64 compile is in progress. No successful AMD64 DLL artifact has been verified yet. The exact CS:S `server.dll` has now been supplied and fingerprinted; x64 gamedata generation and validation are the next major runtime milestone. The matching PDB was not supplied.
