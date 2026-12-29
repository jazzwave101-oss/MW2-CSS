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
- **Safety guard:** the experimental Windows x64 DLL intentionally refuses runtime startup until x64 gamedata is generated and validated. The old Windows gamedata patterns are x86 and must not be used on x64.

## Why a successful compile is not yet an NPC implementation

The 2024 upstream release provides a Linux `.so`. Its CMake file explicitly builds with `-m32` and has an unfinished non-Linux branch. Its existing Windows byte signatures and hard-coded offsets target the old 32-bit CS:S binary. A 64-bit DLL can compile and still crash if any function signature, vtable slot, structure layout, or global offset is wrong.

SourceMod's x64-safe detour backend solves the hook/trampoline architecture problem; it does not generate CS:S engine signatures automatically.

## Next runtime-port milestone

Generate and validate gamedata against the exact Windows x64 game binaries used by the listen server. At minimum, this requires the matching CS:S `server.dll` (and engine binary/build identity where signatures cross modules). The game DLLs should be used locally for analysis and must not be committed to this repository or included in the distributable artifact.

Once x64 gamedata and layout checks are validated, remove the intentional `SDK_OnLoad` refusal, then test in this order:

1. Extension load/unload without hooks.
2. Entity class registration and `CreateEntityByName` probes.
3. NPC spawn/precache and model/sound availability.
4. NPC think/AI scheduling, navigation and damage.
5. Team relationships and Doctrines reinforcement call-ins.

## Current status

This branch is an experimental port/build track, not a working replacement for the Linux extension yet. A CI build is required to identify remaining MSVC incompatibilities. The first attempt after the SourceHook correction is running; the last completed attempt failed because the newer Metamod header revision had removed `sh_list.h`. Compile success and AMD64 PE verification do not imply successful in-game NPC AI.
