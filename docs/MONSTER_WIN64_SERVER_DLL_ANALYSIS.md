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

The original `monster.cstrike.games.txt` gamedata contains 570 offset entries and 56 signature entries. Of the signature entries, 49 have Windows patterns in the original file; those patterns were authored for the older 32-bit Windows build and cannot be carried over to this x64 binary. The 570 offsets include vtable slots and data offsets; they also require x64 verification rather than blind reuse.

The extension's optional `TEST_SIGNATURE` check is enabled in upstream source and scans Windows patterns from the gamedata file. It will reject a file if any configured Windows signature pattern fails to resolve. Separately, the extension reads many vtable indices, global addresses, and data offsets during initialization and level setup.

## Required next input for reliable symbol mapping

The matching `server.pdb` is the best next input. It can provide function symbols and type/layout metadata for this exact binary. It is not safe to substitute a PDB from another CS:S update, even if the filename is also `server.pdb`.

If the PDB is not present in the normal CS:S installation, the user can search their Steam library for `server.pdb`; if found, upload that file. Do not commit or redistribute it. If unavailable, continue with manual reverse engineering of the DLL and keep the runtime loader guard enabled until signatures, vtable offsets, globals, and structure layouts have been independently validated.

## Build status relationship

This analysis does not change the runtime safety gate. The current Windows x64 native-extension branch remains compile/port development only. Its build now pins a pre-KHook Metamod revision that retains the legacy SourceHook headers the upstream extension includes. A successful DLL build would not by itself validate the engine hooks.
