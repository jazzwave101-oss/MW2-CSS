# CS:S Windows x64 server.dll analysis

## Supplied binary

The user supplied `server.dll` for the active CS:S x64 Windows installation. The file was inspected locally and is not committed to this repository.

- SHA-256: `5dd40ac953a64f7a865333c2d13d42b6c8b10123ff0cc9b0513e78aed67fad6c`
- PE format: PE32+ / AMD64
- Image base: `0x180000000`
- SizeOfImage: `0x008c0000`
- Entry point RVA: `0x427c14`
- Linker: MSVC 14.38
- COFF timestamp: `2026-12-15 20:06:58 UTC`
- Build configuration embedded in source paths: `rel_multiplayer_win64`
- PDB build folder: `Release_cstrike`

## CodeView identity

The PE debug directory contains an RSDS CodeView record:

- PDB path embedded by linker: `C:\\buildworker\\rel_multiplayer_win64\\build\\src\\game\\server\\Release_cstrike\\server.pdb`
- PDB GUID: `CCC4C509-93AE-470F-8E55-C1A9C2866D14`
- PDB age: `44`
- Symbol-server lookup key format: `CCC4C50993AE470F8E55C1A9C2866D144`

The record identifies the exact PDB needed for this DLL. The PDB itself was not included in the upload. The embedded path is the build worker's path, not a local path that can be opened on the user's PC.

## Exports and code confirmation

The DLL exports five names:

- `?BombTargetTouch@CBombTarget@@QEAAXPEAVCBaseEntity@@@Z`
- `?BombTargetUse@CBombTarget@@QEAAXPEAVCBaseEntity@@0W4USE_TYPE@@M@Z`
- `?BuyZoneTouch@CBuyZone@@QEAAXPEAVCBaseEntity@@@Z`
- `CreateInterface`
- `cvar`

The binary contains source/build path strings for the NPC implementation, including `ai_basenpc.cpp`, `ai_basenpc_schedule.cpp`, `ai_behavior_assault.cpp`, `ai_dynamiclink.cpp`, `baseanimating.cpp`, `baseentity.cpp`, and NextBot source units. It also contains type and diagnostic strings for `CAI_BaseNPC`, `CAI_Navigator`, `CAI_TacticalServices`, `CBaseAnimating`, `CBaseCombatCharacter`, and `CBaseEntity`. This confirms that the target server binary contains the NPC/AI implementation required by the extension.

## Implications for the extension

A structured KeyValues parse of the pinned `monster.cstrike.games.txt` reports 597 offset records and 174 signature records (including records whose names carry trailing comments). Of the signature records, 164 have legacy Windows byte patterns; those patterns were authored for the older 32-bit Windows build and cannot be carried over to this x64 binary. The offset records mix vtable slot indices, object-member displacements, and instruction-relative offsets; they require type-by-type x64 verification rather than blind reuse. The structured counts supersede the earlier rough count in this analysis.

The extension's optional `TEST_SIGNATURE` check is enabled in upstream source and scans Windows patterns from the gamedata file. It will reject a file if any configured Windows signature pattern fails to resolve. Separately, the extension reads many vtable indices, global addresses, and data offsets during initialization and level setup.

## Required next input for reliable symbol mapping

The matching `server.pdb` is the best next input. It can provide function symbols and type/layout metadata for this exact binary. It is not safe to substitute a PDB from another CS:S update, even if the filename is also `server.pdb`.

If the PDB is not present in the normal CS:S installation, the user can search their Steam library for `server.pdb`; if found, upload that file. Do not commit or redistribute it. If unavailable, continue with manual reverse engineering of the DLL and keep the runtime loader guard enabled until signatures, vtable offsets, globals, and structure layouts have been independently validated.

## Build status relationship

This analysis does not change the runtime safety gate. The current Windows x64 native-extension branch remains compile/port development only. Its build now pins a pre-KHook Metamod revision that retains the legacy SourceHook headers the upstream extension includes. A successful DLL build would not by itself validate the engine hooks.


## MSVC x64 RTTI and vtable extraction

The supplied image's MSVC RTTI has been independently parsed from its .rdata and .data sections. This confirms the x64 Complete Object Locator (COL) layout used by the new reader:

- COL signature is `1`.
- The COL stores RVAs for the TypeDescriptor and ClassHierarchyDescriptor.
- The COL includes `pSelf`; the module base is recovered as `COL address - pSelf RVA`.
- The ClassHierarchyDescriptor and BaseClassDescriptor records use 32-bit RVAs and 32-bit PMD fields.
- TypeDescriptors are present in the writable data section and contain a pointer to the MSVC `type_info` vftable followed by the decorated class name.

The exact server binary reports the following RTTI hierarchies and primary vtable addresses. Vtable slot counts below are the consecutive pointers resolving into the server's executable section before the next non-code entry; they are extracted from this binary, not copied from the x86 gamedata.

| Class | Primary vtable RVA | COL RVA | Consecutive code entries | Hierarchy entries |
|---|---:|---:|---:|---:|
| `CAI_BaseNPC` | `0x47E3E0` | `0x5DABD0` | 501 | 11 |
| `CAI_Navigator` | `0x494E98` | `0x5DD048` | 22 | 4 |
| `CBaseEntity` | `0x4A46E8` | `0x5DF898` | 195 | 4 |
| `CBaseAnimating` | `0x49E278` | `0x5DED28` | 223 | 5 |
| `CBaseCombatCharacter` | `0x4A02E0` | `0x5DEFD8` | 328 | 8 |

The `CAI_BaseNPC` inheritance chain parsed from this binary is:

`CAI_BaseNPC -> CBaseCombatCharacter -> CBaseFlex -> CBaseAnimatingOverlay -> CBaseAnimating -> CBaseEntity -> IServerEntity -> IServerUnknown -> IHandleEntity -> CAI_DefMovementSink -> IAI_MovementSink`.

The parser also located secondary vftables for multiply inherited classes; for example `CAI_Navigator` has a secondary vftable at RVA `0x494F50` associated with COL RVA `0x5DD0D8` (COL object offset 16). These secondary vftables matter when using object pointers that refer to a base subobject rather than the primary vftable.

### `CCollisionEvent` static instance candidate

The same RTTI reader finds the engine's `CCollisionEvent` type with three vftable/COL pairs:

| Complete-object subobject offset | Vftable RVA | COL RVA | Candidate entries |
|---:|---:|---:|---:|
| 0 | `0x51DD40` | `0x5F2058` | 11 |
| 8 | `0x51DDA0` | `0x5F2138` | 5 |
| 16 | `0x51DDD0` | `0x5F2160` | 2 |

A scan of the writable `.data` section finds exactly one reference to each of those three vftables, at consecutive offsets. The three references form one complete object candidate beginning at file offset `0x6A6E90`, image RVA `0x6A8E90`, VA `0x1806A8E90`. The COL offsets 0/8/16 and the consecutive vptr references match the class's three non-virtual bases (`IPhysicsCollisionEvent`, `IPhysicsCollisionSolver`, and `IPhysicsObjectEvent`). This is a strong RTTI-backed candidate for the engine's global `CCollisionEvent` instance, rather than an x86 signature-derived guess.

The object candidate was corroborated in three independent ways:

1. The raw server binary at file offset `0x6A6E90` contains exactly the three expected vtable pointers at object offsets 0, 8 and 16; the `m_inCallback` member at offset `0x208` is initially zero.
2. MSVC's x64 `/d1reportSingleClassLayoutCCollisionEvent` output from the port's pinned SDK headers reports `sizeof(CCollisionEvent) == 536`, `m_inCallback` at decimal offset 520 (`0x208`), and the three base vptrs at 0/8/16.
3. Disassembly of the exact `server.dll` contains multiple RIP-relative references to VA `0x1806A8E90`. One initialization sequence passes `object+8`, `object`, and `object+16` to the VPhysics environment vtable at byte offsets `0x108`, `0x148`, and `0x150`. The pinned x64 SDK declaration order maps these slots to `SetCollisionSolver`, `SetCollisionEventHandler`, and `SetObjectEventHandler`, respectively. This ties the three pointers directly to the live VPhysics callback registration path rather than merely to a class-shaped static object.

The x64 port build script contains an exact-build resolver for this instance. It checks the server PE machine, COFF timestamp, image size, CodeView GUID/age, the three vtable RVAs, and uniqueness of the vptr triplet in the writable `.data` section before using the object. For the Windows x64 build, it uses that object plus `IPhysics::GetActiveEnvironmentByIndex(0)->IsInSimulation()` to implement the old `PhysIsInCallback` behavior, and skips the obsolete x86 `g_Collisions` gamedata lookup. If the module does not match the exact supplied server build, initialization fails safely. This resolver compiled successfully in CI run #42 and its AMD64 artifact was uploaded. It has not been runtime-tested in CS:S.

## CBaseEntityOutput::FireOutput x64 candidate

The next active function signature in CEntityManager::Init is the legacy Windows FireOutput entry. The supplied server binary contains a strongly matching implementation at image RVA 0x164C00 (VA 0x180164C00):

- The exact 42-byte entry sequence `48 8B C4 48 89 50 10 48 89 48 08 41 54 41 55 41 56 41 57 48 81 EC C8 01 00 00 4C 8B 71 18 45 33 ED 4D 8B F9 4D 8B E0 4D 85 F6` occurs once in the file, at raw offset 0x164000, which maps to RVA 0x164C00 in the .text section.
- The x64 prologue saves the fifth argument from the stack, uses RCX as the CBaseEntityOutput *this pointer, and preserves R8/R9 as the activator and caller. The body treats the aggregate variant_t argument as an indirect pointer in RDX, consistent with the x64 MSVC ABI for this parameter type.
- The method body reads the output action list from [this+0x18], iterates it, processes event delay and finite-fire counter at action offset 0x1C, and references the diagnostic string `Removing from action list` (RVA 0x4B4ED8). These operations match the pinned SDK implementation of CBaseEntityOutput::FireOutput(variant_t, CBaseEntity *, CBaseEntity *, float).
- The PE exception directory has a runtime-function entry beginning at RVA 0x164C00 and a chained body range beginning at RVA 0x164C30 and ending at 0x165222, consistent with the split prologue/body layout.

This is a high-confidence mapping for the second active x86 signature. The build script now reuses the same server PE/CodeView identity gate as the collision-global resolver, compares the exact entry bytes at RVA 0x164C00, requires that byte sequence to be unique in executable .text, and assigns the validated address to the x64 FireOutputFuncType. The old gamedata pattern remains in use for non-x64 builds only. CI run #43 successfully compiled both exact-build resolvers and passed AMD64 PE verification; the artifact remains compile-only and has not been loaded into CS:S.
The current follow-up build also switches upstream `TEST_SIGNATURE` off only for `_WIN64`, because its old Windows byte-pattern set is IA-32. This prevents that diagnostic pass from rejecting the new architecture merely because it is scanning the wrong patterns; it does not validate or replace the other signatures that the extension still needs. The runtime guard remains active while those remaining global, allocator, vtable, and data-layout dependencies are recovered.

This extraction validates the basic MSVC x64 COL/CHD/BCD RVA interpretation. It does **not** identify private method names or function prototypes, and it does not supply the hundreds of function and global-variable mappings required by the old extension's GameConfig. The custom NPC class implementations such as `npc_zombie` and `npc_antlionguard` are compiled into the extension itself, not exposed as native concrete classes by these RTTI entries.
