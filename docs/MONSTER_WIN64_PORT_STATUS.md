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
- Adds a local PE/RTTI reconnaissance script and class reports for the supplied `server.dll`; these are investigative outputs, not yet x64 gamedata or a symbol/signature database.
- Aligns the native target's MSVC Release runtime with the pinned x64 SDK static libraries (`/MT`). The remaining vehicle-only parser/data-map link references are stubbed inside the existing `CEntity/physics.cpp` translation unit, which already has the compatible `vehicle_sounds.h` include context. The stubs are inert; vehicle entities remain excluded.
- Removes the upstream 32-bit `AI_TaskFailureCode_t` alias during the build so the SDK's pointer-sized `intp` definition is used on x64. This also avoids truncating string-backed task-failure values.
- Narrows the experimental build to the NPC reinforcement core by excluding legacy `CPropVehicle` / four-wheel vehicle physics sources and removing only the zombie/antlion vehicle-driver interaction branches. Vehicle entities and their special collision behavior are not part of this build yet.
- **Safety guard:** the experimental Windows x64 DLL intentionally refuses runtime startup until x64 gamedata is generated and validated. The old Windows gamedata patterns are x86 and must not be used on x64.

## Why a successful compile is not yet an NPC implementation

The upstream repository does not provide a ready-to-load x64 Windows extension. Its Visual Studio solution and project define every configuration as `Win32`; the Counter-Strike: Source Release configuration explicitly targets `MachineX86` and defines `WIN32`. Its CMake configuration also contains `-m32`, and the legacy assembly helper assumes IA-32 registers and 4-byte operands. There are no x64 Visual Studio configurations. These settings confirm that the original native Windows build is 32-bit. The SourcePawn `.smx` layer is separate from this native DLL and does not make the native extension architecture-compatible. A 64-bit DLL can compile and still crash if any function signature, vtable slot, structure layout, or global offset is wrong.

SourceMod's x64-safe detour backend solves the hook/trampoline architecture problem; it does not generate CS:S engine signatures automatically.

## Gamedata audit of the pinned upstream file

The pinned upstream CS:S gamedata contains **174 signature records and 597 offset records** (parsed as nested KeyValues records, including entries whose names have trailing comments):

- 164 signatures have legacy Windows byte patterns; 173 have Linux symbol names.
- 172 signatures explicitly declare `library "server"`; two `CUtlMemoryPool` signature records omit the library field.
- 590 offsets have Windows values; 559 have Linux values.
- Ten signature records have no Windows value: `g_pGameRules`, `GetModelPtr`, `PhysicsRunThink`, `m_iNumEvents`, `g_pNotify`, `s_nCurrIterVal`, `s_bIsIterating`, `CTriggerHurt_HurtAllTouchers`, `CUtlMemoryPool::Alloc_uint`, and `CUtlMemoryPool::Free`.
- Seven offset records have no Windows value: `m_Activity`, `GetDriver`, `SetupMove`, `m_ragdoll`, `m_bInChoreo`, `m_iVehicleAnalogBias`, and `m_nIterVal`.
- `CreateGameRulesObject` is the only signature record without a Linux value.
- The existing Windows byte-pattern signatures are IA-32 patterns and are not usable as x64 signatures.
- The numeric offset table is mixed: most entries are virtual-function slot indices, while a smaller subset are object-member displacements or instruction-relative offsets. Virtual slot indices are not pointer-sized byte offsets; they can remain the same across x86/x64 when the class declaration order is unchanged. Each class still needs to be checked against this exact binary. Object-member and instruction-relative offsets must be recalculated for x64.

The counts above supersede the earlier rough inventory. Keep every game binary local; do not commit or package the user's `server.dll` or any matching PDB.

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

The pinned CS:S SDK's `CGameRules` declaration order maps the upstream Windows gamedata's GameRules virtual indices to the current binary's primary table. Checked entries include `Damage_NoPhysicsForce=20`, `GetNextBestWeapon=28`, `ShouldCollide=29`, `GetViewVectors=31`, `IsSkillLevel=49`, `IsTeamplay=56`, `FlPlayerFallDamage=62`, `FPlayerCanTakeDamage=63`, `RadiusDamage=68`, `IsSpawnPointValid=76`, `DeathNotice=82`, `FAllowNPCs=119`, and `EndMultiplayerGame=120`. The current table's slot 119 points to RVA `0x49600`, whose function body returns boolean true; this is consistent with the `FAllowNPCs` hook. This validates the GameRules vtable-index subset, not the entire offset table. A second independently RTTI-located table, `CGameMovement`, is at RVA `0x4EBA98` with 55 candidate slots; using the pinned SDK declaration order, slots 34 and 44 point to executable function RVAs `0x1C1F50` and `0x1BC0F0`, respectively. The validation records the table address, slot and target function RVA against the server binary SHA-256 above; it does not yet add these values to a runtime gamedata file.

The target entity names `npc_zombie` and `npc_antlionguard` were not found in the supplied server binary's strings or RTTI. The server does contain the general AI base types, including `CAI_BaseNPC`; the target NPC classes therefore need to be supplied and registered by the custom NPC extension rather than enabled as built-in CS:S entities.

## Next runtime-port milestone

Generate and validate x64 signatures, virtual offsets, and any required data offsets against the exact CS:S `server.dll` used by the listen server. The current upstream gamedata signature records all target the `server` module; only request another game binary if the source audit reveals a real cross-module dependency.

Once x64 gamedata and layout checks are validated, remove the intentional `SDK_OnLoad` refusal, then test in this order:

1. Extension load/unload without hooks.
2. Entity class registration and `CreateEntityByName` probes.
3. NPC spawn/precache and model/sound availability.
4. NPC think/AI scheduling, navigation and damage.
5. Team relationships and Doctrines reinforcement call-ins.

## Latest compile artifact

The first fully successful Windows x64 CI build is run #38, commit `cb6030369bd0fb12f627d462f8982b49f4a2a9f0`:

- Native build step: passed.
- PE architecture verification: passed (`PE32+`, AMD64 `0x8664`).
- Artifact upload: passed.
- Artifact name: `monster-ext-win64-compile-only`; artifact ID `18149522982`.
- DLL size: 5,678,592 bytes.
- DLL SHA-256: `39697d4db5f1a942d17c54027afebe1a0f56c7c41e68de7110bc53d87e6add4a`.
- Archive SHA-256: `aeb1ff648a9305eefc784bec1ab7e422bbea6473fec148c7882871a49b854438`.

The artifact was downloaded and its embedded DLL independently checked for the PE signature and AMD64 machine type. It remains compile-only; `SDK_OnLoad` intentionally returns false on Windows x64 until the gamedata is rebuilt and validated. This success is not a runtime or NPC-spawn test.

## Current status

The branch is still an experimental port track, not a working replacement for the Linux extension. Run #38 now produces a verified AMD64 compile-only DLL; its PE check and artifact upload passed. The x64 server binary has been fingerprinted and RTTI/vftables inspected. Next milestones are x64 signature and data-member-offset recovery, then runtime load and NPC spawn/AI tests. The matching PDB was not supplied.


## Upstream architecture and resource verification

The upstream source tree was checked directly at commit `d5e93565557839f31bf060eb24fb65d3898e8f44`:

- `msvc/sdk.sln` lists its configurations as `Win32` only.
- `msvc/sdk.vcxproj` lists its project configurations as `Win32`; the CS:S Release configuration defines `WIN32` and links with `MachineX86`.
- `CMakeLists.txt` contains `-m32` in the native build configuration.
- `asm/asm.c` implements an IA-32 instruction copier and explicitly models EAX/EBX/ECX/EDX and 4-byte operands.

This independently confirms the warning about the original Windows native extension. The upstream repository is source code, not a supplied 64-bit Windows binary. Our port correctly compiles a separate AMD64 DLL and must not reuse the old Windows signatures or pointer assumptions blindly.

The user-provided `hl2_scripts.zip` was also inspected. It contains 87 text files: 51 under `scripts/sm_monster/` and 36 under `scripts/vehicles/`. The upstream extension calls `soundemitterbase->AddSoundOverrides` for 35 distinct `scripts/sm_monster/*.txt` sound-script files; its AI behavior code also reads `scripts/sm_monster/actbusy.txt` directly. A curated resource archive, `monster-npc-script-resources.zip`, was built from the 51 `scripts/sm_monster/` files with an installation note. It excludes `scripts/vehicles/` because the current x64 build deliberately excludes the old vehicle implementation. These are text resources, not a native binary, SourceMod extension, or gamedata; installing them alone does not register NPC classes.

## Narrowed first-runtime symbol audit

The upstream startup path was traced to identify which x86 values must be replaced before a safe x64 load:

1. `SDK_OnAllLoaded -> LateInit` calls `CEntityManager::Init`, initializes every registered game system, initializes commands, and calls `HelperFunction::Initialize`.
2. `CEntityManager::Init` obtains the entity-factory dictionary through the ServerTools interface. The legacy `EntityFactory` signature call is inside a disabled `#if 0` block and is not an active startup dependency. The x64 port now has exact-build resolvers for `FireOutput` and `PhysIsInCallback`; they validate the supplied server DLL identity and exact code/data patterns instead of consuming the old IA-32 gamedata bytes. The collision callback bridge compiled successfully in CI run #42; the `FireOutput` resolver is being validated in a subsequent build.
3. `HelperFunction::Initialize` registers GameRules hooks for `FAllowNPCs`, `ShouldCollide`, and `IsSpawnPointValid`, plus the `CGameMovement` ladder hook. The GameRules indices 119, 29, and 76 and the movement index 34 have been checked against the supplied binary and pinned SDK declarations. This is a useful validated subset, not sufficient to load the extension.
4. The same initialization path resolves numerous server globals and allocator objects, including `g_Templates`, `s_GameSystems`, AI managers, damage/event queues, collision state, activity registries, and movement helpers. Windows values for these are frequently signature-relative offsets or data addresses; they cannot be copied from x86.
5. `LevelInitPreEntity` resolves additional level-sensitive globals such as `g_EntityCollisionHash`, `g_WorldEntity`, activity/event string registries, activity counters, `sm_pSingleton`, and `g_PhysWorldObject`, then loads AI schedules. These must be validated before NPC creation/AI tests.

The next implementation stage is therefore not simply to change four vtable numbers. It is to replace the active function signatures and rebuild/validate the global and allocator address mappings against the exact server DLL fingerprint above. Keep the runtime guard enabled until all active initialization dependencies and the NPC spawn/AI path are verified.

The Doctrines SourcePawn code already owns the reinforcement lifecycle and creates `npc_zombie` / `npc_antlionguard` by classname once those factories are registered. Its dependency messages have been updated to describe the Windows x64 port accurately; the default `sm_cssmw2_hl2npc_enabled` value remains `0`.

The upstream registration path was verified in `Monster/npc_zombie.cpp`, `Monster/npc_antlionguard.cpp`, `CEntity/IEntityFactory.h`, and `CEntity/CEntityManager.cpp`:

- `CZombie` is bound to `npc_zombie` with `LINK_ENTITY_TO_CUSTOM_CLASS(npc_zombie, cycler, CZombie)`; `CNPC_AntlionGuard` is bound the same way to `npc_antlionguard`.
- The macro creates a custom factory that registers the NPC classname with the entity-factory dictionary obtained from `servertools->GetEntityFactoryDictionary()`, using the engine's `cycler` factory as the base networkable factory.
- `CEntityManager::Init` walks the static custom-factory list and installs each factory before entity creation. The `EntityFactory` gamedata signature is in a disabled `#if 0` block in the active implementation; it is not required by that initialization path.
- The actual class bodies for both NPCs are compiled into the extension. This is why the server DLL's lack of built-in `npc_zombie` and `npc_antlionguard` class strings is expected, and why merely precaching HL2 assets cannot replace the native extension.

This source-to-engine path matches the existing Doctrines use of `CreateEntityByName`. Once native startup, factory installation, and AI initialization pass on x64, the existing reinforcement manager can use the registered classes without a new SourcePawn-side factory API.

## Recovered x64 engine dependencies

The supplied server binary and pinned SDK headers now support two first-stage x64 replacements:

- `PhysIsInCallback` no longer uses the old Windows pattern or the old `g_Collisions` global offset. The build script resolves the live `CCollisionEvent` static object by exact PE/CodeView fingerprint, its three RTTI-derived vtable pointers, and a unique matching triplet in `.data`. The MSVC layout report confirms the object is 536 bytes and `m_inCallback` is at `0x208`. The callback wrapper combines that counter with `IPhysicsEnvironment::IsInSimulation()`.
- `FireOutput` has an exact-build resolver for `CBaseEntityOutput::FireOutput` at RVA `0x164C00`. Its unique 42-byte prologue, action-list traversal, finite-fire logic, diagnostic string reference and PE unwind ranges match the pinned SDK implementation. Its code resolver is committed and in CI validation.
- The upstream `TEST_SIGNATURE` check is hard-coded on and scans old x86 Windows patterns. The current build patch switches it off only for `_WIN64`, so stale byte signatures are not misrepresented as compatible. This does not substitute for rebuilding the signatures actually needed by the remaining hooks and global lookups.

CI run #42 (`b3e1e7e`) passed native compilation, AMD64 PE verification and artifact upload with the `CCollisionEvent` resolver in place. The downloaded artifact remains compile-only because the intentional `SDK_OnLoad` guard is still active. Later commits add the `FireOutput` resolver and the x64-only signature-test switch; those changes need their own successful build and still do not establish runtime compatibility.
