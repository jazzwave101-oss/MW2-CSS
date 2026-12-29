[CmdletBinding()]
param(
    [string]$NpcSourceCommit = "d5e93565557839f31bf060eb24fb65d3898e8f44",
    [string]$SourceModCommit = "b41188c7c",
    [string]$Hl2SdkCommit = "286b555929381b82adb0ccc9a1c793bde0e9e0bf",
    [string]$MetamodCommit = "7ec0f16948ab3a0910a98b4ac10e1c0e360d5339"
)

$ErrorActionPreference = "Stop"
$PortRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$DepsRoot = Join-Path $PortRoot "deps"
$WorkRoot = Join-Path $DepsRoot "work"
$BuildRoot = Join-Path $PortRoot "build"

foreach ($tool in @("git", "cmake")) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "Required build tool '$tool' was not found."
    }
}

function Invoke-Git {
    param([string]$WorkingDirectory, [string[]]$Arguments)
    & git -C $WorkingDirectory @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "git $($Arguments -join ' ') failed in $WorkingDirectory (exit $LASTEXITCODE)."
    }
}

function Sync-PinnedRepo {
    param(
        [string]$Path,
        [string]$Url,
        [string]$Commit,
        [switch]$Submodules
    )

    if (-not (Test-Path (Join-Path $Path ".git"))) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path) | Out-Null
        & git clone $Url $Path
        if ($LASTEXITCODE -ne 0) {
            throw "Could not clone $Url."
        }
    }

    Invoke-Git $Path @("fetch", "--tags", "origin")
    Invoke-Git $Path @("checkout", "--detach", $Commit)

    if ($Submodules) {
        Invoke-Git $Path @("submodule", "update", "--init", "--recursive")
    }
}

New-Item -ItemType Directory -Force -Path $WorkRoot | Out-Null

$NpcRoot = Join-Path $WorkRoot "npcs-in-css"
$SourceModRoot = Join-Path $WorkRoot "sourcemod"
$Hl2SdkRoot = Join-Path $WorkRoot "hl2sdk-css"
$MetamodRoot = Join-Path $WorkRoot "metamod-source"

Write-Host "Syncing pinned upstream NPC source..." -ForegroundColor Cyan
Sync-PinnedRepo $NpcRoot "https://github.com/mipek/npcs-in-css.git" $NpcSourceCommit

Write-Host "Syncing SourceMod SDK and its SafetyHook submodule..." -ForegroundColor Cyan
Sync-PinnedRepo $SourceModRoot "https://github.com/alliedmodders/sourcemod.git" $SourceModCommit -Submodules

Write-Host "Syncing current CS:S x64 SDK..." -ForegroundColor Cyan
Sync-PinnedRepo $Hl2SdkRoot "https://github.com/alliedmodders/hl2sdk.git" $Hl2SdkCommit

Write-Host "Syncing Metamod:Source headers..." -ForegroundColor Cyan
Sync-PinnedRepo $MetamodRoot "https://github.com/alliedmodders/metamod-source.git" $MetamodCommit

$SafetyHookHeader = Join-Path $SourceModRoot "public\safetyhook\include\safetyhook.hpp"
$ModernDetourHeader = Join-Path $SourceModRoot "public\CDetour\detours.h"
$ModernDetourSource = Join-Path $SourceModRoot "public\CDetour\detours.cpp"
foreach ($required in @($SafetyHookHeader, $ModernDetourHeader, $ModernDetourSource)) {
    if (-not (Test-Path $required)) {
        throw "Required x64-safe SourceMod component missing: $required"
    }
}

# The upstream extension's home-grown detour implementation emits IA-32
# trampolines. Replace it with SourceMod's SafetyHook-backed CDetour API.
$sourceFiles = Get-ChildItem -Path $NpcRoot -Recurse -File -Include *.cpp,*.h
foreach ($sourceFile in $sourceFiles) {
    $text = [System.IO.File]::ReadAllText($sourceFile.FullName)
    if ([string]::IsNullOrEmpty($text)) { continue }
    $updated = $text.Replace('#include "CDetour/detours.h"', '#include <detours.h>')
    $updated = $updated.Replace('#include "CDetour/detourhelpers.h"', '#include <detourhelpers.h>')
    if ($updated -ne $text) {
        Set-Content -LiteralPath $sourceFile.FullName -Value $updated -Encoding utf8NoBOM
    }
}

$PhysicsSource = Join-Path $NpcRoot "CEntity\physics.cpp"
$physicsText = Get-Content -LiteralPath $PhysicsSource -Raw
$vehicleStubMarker = "// NPC-only vehicle link stubs (intentionally inert)."
if (-not $physicsText.Contains($vehicleStubMarker)) {
    $vehicleStubs = @'
// NPC-only vehicle link stubs (intentionally inert).
// The prebuilt HL2SDK tier library includes physics.obj, whose optional
// vehicle-sound parsing symbols normally come from vehicle_baseserver.cpp.
// Vehicle entities are excluded from this extension build, so these methods
// only satisfy otherwise-unused link references. Do not call them.
datamap_t *vehicle_gear_t::GetDataDescMap(void) { return nullptr; }
datamap_t *vehicle_crashsound_t::GetDataDescMap(void) { return nullptr; }
datamap_t *vehiclesounds_t::GetDataDescMap(void) { return nullptr; }

CVehicleSoundsParser::CVehicleSoundsParser(void)
    : m_iCurrentGear(-1), m_iCurrentState(-1), m_iCurrentCrashSound(-1) {}
void CVehicleSoundsParser::ParseKeyValue(void *pData, const char *pKey, const char *pValue)
{
    (void)pData; (void)pKey; (void)pValue;
}
void CVehicleSoundsParser::SetDefaults(void *pData) { (void)pData; }
'@
    $physicsText += [Environment]::NewLine + $vehicleStubs + [Environment]::NewLine
    Set-Content -LiteralPath $PhysicsSource -Value $physicsText -Encoding utf8NoBOM
}

$CMakeFile = Join-Path $NpcRoot "CMakeLists.txt"
$cmake = Get-Content -LiteralPath $CMakeFile -Raw

# This experimental NPC build deliberately excludes the vehicle framework.
# Its old vehicle physics sources pull in the full engine CBaseEntity hierarchy,
# while the CEntity NPC framework intentionally uses its own entity wrappers.
$vehicleOnlySources = @(
    "CEntity/modify/vehicle_viewblend_shared.cpp",
    "CEntity/modify/fourwheelvehiclephysics.cpp",
    "CEntity/modify/fourwheelvehiclephysics.h",
    "CEntity/Class/CPropVehicle.cpp",
    "CEntity/Class/CPropVehicle.h",
    "Custom/vehicle_base.cpp",
    "Custom/vehicle_jeep.cpp",
    "Custom/vehicle_jeep.h",
    "Custom/vehicle_prisoner_pod.cpp"
)
foreach ($sourcePath in $vehicleOnlySources) {
    $sourcePattern = '(?m)^[ \t]*' + [regex]::Escape($sourcePath) + '[ \t]*,?[ \t]*\r?\n'
    $sourceCount = ([regex]::Matches($cmake, $sourcePattern)).Count
    if ($sourceCount -gt 1) {
        throw "Found duplicate vehicle-only CMake entries for $sourcePath."
    }
    if ($sourceCount -eq 1) {
        $cmake = [regex]::Replace($cmake, $sourcePattern, '')
    }
}


# Replace the upstream 32-bit MSVC RTTI parser with a bounds-checked x64
# CompleteObjectLocator/RVA reader compiled from this repository.
$Win64RttiSource = Join-Path $PortRoot "src\rtti_win64.cpp"
if (-not (Test-Path $Win64RttiSource)) {
    throw "The x64 RTTI implementation is missing: $Win64RttiSource"
}
$Win64RttiSourceCmake = $Win64RttiSource.Replace('\','/')
if (-not $cmake.Contains("CEntity/rtti.cpp")) {
    throw "Could not locate the upstream CEntity RTTI source entry."
}
$cmake = $cmake.Replace("CEntity/rtti.cpp", $Win64RttiSourceCmake)
$cmake = $cmake.Replace("cmake_minimum_required(VERSION 3.30)", "cmake_minimum_required(VERSION 3.21)")
$cmake = $cmake.Replace("project(npcs-in-css)", "project(npcs-in-css LANGUAGES CXX)")
# The pinned x64 HL2SDK static libraries were built with /MT. Match their
# Release CRT selection instead of the CMake default /MD to avoid LNK2038.
$runtimePolicy = @'
if(MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()
'@
$cmake = $cmake.Replace("project(npcs-in-css LANGUAGES CXX)", "project(npcs-in-css LANGUAGES CXX)" + [Environment]::NewLine + $runtimePolicy)
$cmake = [regex]::Replace($cmake, '(?m)^set\(CMAKE_C_COMPILER.*\r?\n', '')
$cmake = [regex]::Replace($cmake, '(?m)^set\(CMAKE_CXX_COMPILER.*\r?\n', '')
$cmake = [regex]::Replace($cmake, '(?m)^\s*asm/asm\.c,?\s*\r?\n', '')
$modernDetourSourcePath = (Join-Path $SourceModRoot "public\CDetour\detours.cpp").Replace('\','/')
$cmake = $cmake.Replace("CDetour/detours.cpp", $modernDetourSourcePath)

# Replace upstream GNU/Linux compiler flags, 32-bit linker options and the
# unfinished non-Linux CMake branch with native MSVC x64 settings.
$start = $cmake.IndexOf("target_compile_definitions(npcs-in-css")
$end = $cmake.IndexOf("target_include_directories(npcs-in-css")
if ($start -lt 0 -or $end -lt 0 -or $end -le $start) {
    throw "Could not locate the expected upstream CMake compile/link section."
}

$hl2Lib = (Join-Path $Hl2SdkRoot "lib\public\x64").Replace('\','/')
$replacement = @"
target_compile_definitions(npcs-in-css PRIVATE
    COMPILER_MSVC
    COMPILER_MSVC64
    WIN64
    _CRT_SECURE_NO_WARNINGS
    _CRT_NONSTDC_NO_DEPRECATE
    _SILENCE_CXX17_CODECVT_HEADER_DEPRECATION_WARNING
    NOMINMAX
    BASEENTITY_H
    BASEENTITY_SHARED_H
    ENTITYOUTPUT_H
    UTIL_H
    UTIL_SHARED_H
    stricmp=_stricmp
    strnicmp=_strnicmp
)

target_compile_options(npcs-in-css PRIVATE
    /W3
    /EHsc
)

target_compile_features(npcs-in-css PRIVATE cxx_std_23)

target_link_libraries(npcs-in-css PRIVATE
    "$hl2Lib/tier0.lib"
    "$hl2Lib/tier1.lib"
    "$hl2Lib/tier2.lib"
    "$hl2Lib/tier3.lib"
    "$hl2Lib/mathlib.lib"
    "$hl2Lib/vstdlib.lib"
)

"@
$safetyHookRoot = (Join-Path $SourceModRoot "public\safetyhook").Replace('\','/')
$safetyHookBuild = (Join-Path $BuildRoot "safetyhook-build").Replace('\','/')
$safetyHookCmake = 'set(SAFETYHOOK_FETCH_ZYDIS ON CACHE BOOL "Fetch the Zydis decoder for SafetyHook" FORCE)' +
    [Environment]::NewLine + 'add_subdirectory("' + $safetyHookRoot + '" "' + $safetyHookBuild + '")' +
    [Environment]::NewLine + 'target_link_libraries(npcs-in-css PRIVATE safetyhook::safetyhook)' +
    [Environment]::NewLine
$replacement = $replacement.Replace('target_link_libraries(npcs-in-css PRIVATE', $safetyHookCmake + 'target_link_libraries(npcs-in-css PRIVATE')
$cmake = $cmake.Substring(0, $start) + $replacement + $cmake.Substring($end)

# Point the compiler at SourceMod's SafetyHook-backed CDetour headers.
$includeStart = $cmake.IndexOf("target_include_directories(npcs-in-css")
$includeEnd = $cmake.IndexOf(")", $includeStart)
if ($includeStart -lt 0 -or $includeEnd -lt 0) {
    throw "Could not locate upstream CMake include directories."
}
$includeBlock = $cmake.Substring($includeStart, $includeEnd - $includeStart)
$includeBlock = [regex]::Replace($includeBlock, '(?m)^\s*CDetour\s*\r?\n', '')
$smPublic = (Join-Path $SourceModRoot "public").Replace('\','/')
$safetyHookInclude = (Join-Path $SourceModRoot "public\safetyhook\include").Replace('\','/')
$modernDetourInclude = (Join-Path $SourceModRoot "public\CDetour").Replace('\','/')
$includeBlock += [Environment]::NewLine + '        "' + $smPublic + '"'
$includeBlock += [Environment]::NewLine + '        "' + $modernDetourInclude + '"'
$includeBlock += [Environment]::NewLine + '        "' + $safetyHookInclude + '"'
$includeBlock += [Environment]::NewLine + '        "' + (Join-Path $MetamodRoot "core\sourcehook").Replace('\','/') + '"'
$cmake = $cmake.Substring(0, $includeStart) + $includeBlock + $cmake.Substring($includeEnd)

# Place the DLL in SourceMod's x64 extension search directory.
$portOutput = (Join-Path $BuildRoot "package\addons\sourcemod\extensions\x64").Replace('\','/')
$cmake += [Environment]::NewLine + 'set_target_properties(npcs-in-css PROPERTIES RUNTIME_OUTPUT_DIRECTORY "' + $portOutput + '" LIBRARY_OUTPUT_DIRECTORY "' + $portOutput + '")'
foreach ($config in @("DEBUG", "RELEASE", "RELWITHDEBINFO", "MINSIZEREL")) {
    $cmake += [Environment]::NewLine + 'set_target_properties(npcs-in-css PROPERTIES RUNTIME_OUTPUT_DIRECTORY_' + $config + ' "' + $portOutput + '" LIBRARY_OUTPUT_DIRECTORY_' + $config + ' "' + $portOutput + '")'
}

# Emit the exact MSVC x64 layout for the engine-owned CCollisionEvent mirror.
# This is a one-build reconnaissance aid used to validate the m_inCallback offset
# against the class declaration compiled with the same pinned x64 HL2SDK headers.
if ($cmake -notmatch 'CEntity/physics\.cpp') {
    throw "Could not find CEntity/physics.cpp for the CCollisionEvent layout report."
}
if ($cmake -match 'd1reportSingleClassLayoutCCollisionEvent') {
    throw "The CCollisionEvent layout report flag is already present."
}
$cmake += [Environment]::NewLine + 'set_source_files_properties(CEntity/physics.cpp PROPERTIES COMPILE_OPTIONS "/d1reportSingleClassLayoutCCollisionEvent")' + [Environment]::NewLine

Set-Content -LiteralPath $CMakeFile -Value $cmake -Encoding utf8NoBOM

# The upstream Linux symbol resolver uses dladdr/dlopen. Windows uses byte
# signatures, so keep the POSIX-only branch out of the MSVC translation unit.
$ExtensionFile = Join-Path $NpcRoot "extension.cpp"
$extension = Get-Content -LiteralPath $ExtensionFile -Raw
$oldSymbolResolver = @'
				if (value[0] == '@')
				{
					Dl_info info;
					if (dladdr(addrInBase, &info) != 0) {
						void *handle = dlopen(info.dli_fname, RTLD_NOW);
						if (handle) {
							addr = memutils->ResolveSymbol(handle, value+1);
							dlclose(handle);
						}
					}
				} else {
'@
$newSymbolResolver = @'
				if (value[0] == '@')
				{
#if defined(PLATFORM_POSIX)
					Dl_info info;
					if (dladdr(addrInBase, &info) != 0) {
						void *handle = dlopen(info.dli_fname, RTLD_NOW);
						if (handle) {
							addr = memutils->ResolveSymbol(handle, value+1);
							dlclose(handle);
						}
					}
#else
					// Windows symbol resolution is disabled until x64 gamedata is authored.
					addr = nullptr;
#endif
				} else {
'@
if (-not $extension.Contains($oldSymbolResolver)) {
    throw "Could not locate the POSIX-only symbol resolver in extension.cpp."
}
$extension = $extension.Replace($oldSymbolResolver, $newSymbolResolver)
# The upstream TEST_SIGNATURE pass scans all Windows gamedata byte patterns.
# Those patterns target IA-32 and must never be treated as valid on Win64.
$testSignaturePattern = '(?m)^#define[ \t]+TEST_SIGNATURE[ \t]+1'
$testSignatureMatches = [regex]::Matches($extension, $testSignaturePattern)
if ($testSignatureMatches.Count -ne 1) {
    throw "Expected one upstream TEST_SIGNATURE define; found $($testSignatureMatches.Count)."
}
$testSignatureReplacement = '#if defined(_WIN64)' + [Environment]::NewLine +
    '#define TEST_SIGNATURE 0' + [Environment]::NewLine +
    '#else' + [Environment]::NewLine +
    '#define TEST_SIGNATURE 1' + [Environment]::NewLine +
    '#endif'
$extension = [regex]::Replace($extension, $testSignaturePattern, $testSignatureReplacement)
# Never run legacy 32-bit gamedata or engine hooks on a 64-bit server.
# This artifact is a compile milestone only, not a live-use extension.
$loadMarker = "bool Monster::SDK_OnLoad(char *error, size_t maxlength, bool late)"
$loadIndex = $extension.IndexOf($loadMarker)
if ($loadIndex -lt 0) {
    throw "Could not locate Monster::SDK_OnLoad in extension.cpp."
}
$bodyIndex = $extension.IndexOf("{", $loadIndex)
if ($bodyIndex -lt 0) {
    throw "Could not locate Monster::SDK_OnLoad body."
}
$guard = @'
{
#if defined(_WIN64)
	g_pSM->Format(error, maxlength,
		"Monster Windows x64 port is compile-only: validated CS:S x64 gamedata is not available yet.");
	return false;
#endif
'@
$extension = $extension.Substring(0, $bodyIndex) + $guard + $extension.Substring($bodyIndex + 1)
Set-Content -LiteralPath $ExtensionFile -Value $extension -Encoding utf8NoBOM

# Replace two legacy DWORD-relative-call calculations with pointer-width
# arithmetic. Their x64 signatures still need to be generated and tested.
$SignFuncFile = Join-Path $NpcRoot "sign_func.cpp"
$sign = Get-Content -LiteralPath $SignFuncFile -Raw
$signHeader = @'
#include "sign_func.h"
#include <cstdint>
'@
$sign = $sign.Replace('#include "sign_func.h"', $signHeader)

$oldSound = @'
	DWORD pGetSoundCtrl_Call;
	if(!g_pGameConf->GetMemSig("g_SoundController", (void**)&pGetSoundCtrl_Call))
'@
$newSound = @'
	void *pGetSoundCtrl_Call = nullptr;
	if(!g_pGameConf->GetMemSig("g_SoundController", &pGetSoundCtrl_Call))
'@
if (-not $sign.Contains($oldSound)) { throw "Could not locate SoundController DWORD pointer." }
$sign = $sign.Replace($oldSound, $newSound)

$oldSoundCalc = @'
	pGetSoundCtrl_Call += pGetSoundCtrl_Offs; // point to call offset E8 >?? ?? ?? ??<
	DWORD dwJmpOffs = *(DWORD*)pGetSoundCtrl_Call;
	GetSoundCtrler_t getSoundController = (GetSoundCtrler_t)(pGetSoundCtrl_Call + 4 + dwJmpOffs);
'@
$newSoundCalc = @'
	uintptr_t callSite = reinterpret_cast<uintptr_t>(pGetSoundCtrl_Call) + static_cast<uintptr_t>(pGetSoundCtrl_Offs);
	int32_t relativeCall = *reinterpret_cast<int32_t *>(callSite);
	GetSoundCtrler_t getSoundController = reinterpret_cast<GetSoundCtrler_t>(
		callSite + sizeof(relativeCall) + static_cast<intptr_t>(relativeCall));
'@
if (-not $sign.Contains($oldSoundCalc)) { throw "Could not locate SoundController rel32 calculation." }
$sign = $sign.Replace($oldSoundCalc, $newSoundCalc)

$oldThink = @'
		DWORD call_ptr;
		if(!g_pGameConf->GetMemSig("SimThink_EntityChanged_cdecl", (void**)&call_ptr))
'@
$newThink = @'
		void *call_ptr = nullptr;
		if(!g_pGameConf->GetMemSig("SimThink_EntityChanged_cdecl", &call_ptr))
'@
if (-not $sign.Contains($oldThink)) { throw "Could not locate SimThink DWORD pointer." }
$sign = $sign.Replace($oldThink, $newThink)

$oldThinkCalc = @'
		call_ptr += call_offs;
		DWORD dwJmpOffs = *(DWORD*)call_ptr;
		func = (func_t)(call_ptr + 4 + dwJmpOffs);
'@
$newThinkCalc = @'
		uintptr_t callSite = reinterpret_cast<uintptr_t>(call_ptr) + static_cast<uintptr_t>(call_offs);
		int32_t relativeCall = *reinterpret_cast<int32_t *>(callSite);
		func = reinterpret_cast<func_t>(callSite + sizeof(relativeCall) + static_cast<intptr_t>(relativeCall));
'@
if (-not $sign.Contains($oldThinkCalc)) { throw "Could not locate SimThink rel32 calculation." }
$sign = $sign.Replace($oldThinkCalc, $newThinkCalc)
Set-Content -LiteralPath $SignFuncFile -Value $sign -Encoding utf8NoBOM

# SourcePawn runtime pointers are 64-bit on this target. The upstream %x /
# unsigned-int key truncates pointers and would collide on Win64.
$CustomManagerFile = Join-Path $NpcRoot "SM\CustomNpcManager.cpp"
$manager = Get-Content -LiteralPath $CustomManagerFile -Raw
$manager = [regex]::Replace($manager,
    'char v\[20\];\s*_snprintf\(v, sizeof\(v\), "%x", \(unsigned int\) the_sp\);',
    'char v[2 * sizeof(void *) + 3];' + [Environment]::NewLine + '	_snprintf(v, sizeof(v), "%p", static_cast<void *>(the_sp));')
$manager = [regex]::Replace($manager,
    'char v\[20\];\s*_snprintf\(v, sizeof\(v\), "%x", \(unsigned int\) npc->sp_runtime\);',
    'char v[2 * sizeof(void *) + 3];' + [Environment]::NewLine + '	_snprintf(v, sizeof(v), "%p", static_cast<void *>(npc->sp_runtime));')
if ($manager -match '\(unsigned int\)\s*(the_sp|npc->sp_runtime)') {
    throw "A 32-bit-truncating SourcePawn runtime pointer cast remains in CustomNpcManager.cpp."
}
Set-Content -LiteralPath $CustomManagerFile -Value $manager -Encoding utf8NoBOM

# CEntityManager also hashes vtable addresses as 32-bit unsigned integers.
$EntityManagerFile = Join-Path $NpcRoot "CEntity\CEntityManager.cpp"
$entityManager = Get-Content -LiteralPath $EntityManagerFile -Raw
$entityManager = [regex]::Replace($entityManager,
    'char vtable\[20\];\s*_snprintf\(vtable, sizeof\(vtable\), "%x", \(unsigned int\) \*\(void \*\*\)pEntity\);',
    'char vtable[2 * sizeof(void *) + 3];' + [Environment]::NewLine + '	_snprintf(vtable, sizeof(vtable), "%p", *(void **)pEntity);')
if ($entityManager -match '\(unsigned int\)\s*\*\(void \*\*\)pEntity') {
    throw "A 32-bit-truncating vtable pointer cast remains in CEntityManager.cpp."
}

# The new RTTI reader can reject invalid/incompatible object layouts. Make
# callers tolerate that result and fall back to the base CEntity wrapper.
$entityManager = [regex]::Replace($entityManager,
    '(?s)IType \*pType = GetType\(pEntity\);\s*IBaseType \*pBase = pType->GetBaseType\(\);\s*do\s*\{\s*const char \*classname = GetTypeName\(pBase->GetTypeInfo\(\)\);\s*value = pFactoryTrie\.retrieve\(classname\);\s*if \(value\)\s*\{\s*break;\s*\}\s*\}\s*while \(pBase->GetNumBaseClasses\(\) && \(pBase = pBase->GetBaseClass\(0\)\)\);\s*pType->Destroy\(\);',
@'
        IType *pType = GetType(pEntity);
        IBaseType *pBase = pType ? pType->GetBaseType() : nullptr;
        while (pBase != nullptr)
        {
            const char *classname = GetTypeName(pBase->GetTypeInfo());
            value = pFactoryTrie.retrieve(classname);
            if (value)
                break;
            pBase = pBase->GetNumBaseClasses() ? pBase->GetBaseClass(0) : nullptr;
        }
        if (pType)
            pType->Destroy();
'@)

$entityManager = [regex]::Replace($entityManager,
    '(?s)IType \*pType = GetType\(pInfo->BaseEntity\(\)\);\s*IBaseType \*pBase = pType->GetBaseType\(\);\s*do\s*\{\s*const char \*classname = GetTypeName\(pBase->GetTypeInfo\(\)\);\s*if\s*\(strcmp\(classname, name\) == 0\)\s*\{\s*count\+\+;\s*\}\s*\}\s*while \(pBase->GetNumBaseClasses\(\) && \(pBase = pBase->GetBaseClass\(0\)\)\);\s*pType->Destroy\(\);',
@'
        IType *pType = GetType(pInfo->BaseEntity());
        IBaseType *pBase = pType ? pType->GetBaseType() : nullptr;
        while (pBase != nullptr)
        {
            const char *classname = GetTypeName(pBase->GetTypeInfo());
            if (strcmp(classname, name) == 0)
                count++;
            pBase = pBase->GetNumBaseClasses() ? pBase->GetBaseClass(0) : nullptr;
        }
        if (pType)
            pType->Destroy();
'@)

if ($entityManager -match 'pType->GetBaseType\(\);\s*do\s*\{') {
    throw "An unguarded legacy RTTI traversal remains in CEntityManager.cpp."
}
# On Win64, replace the x86 PhysIsInCallback pattern with the exact-build RTTI-backed
# CCollisionEvent singleton discovered in the supplied CS:S server.dll. The helper
# validates PE/CodeView identity and the three engine vtables before exposing it.
$collisionHeader = '#include "rtti.h"'
$collisionHeaderReplacement = @'
#include "rtti.h"
#if defined(_WIN64)
#include <windows.h>
#include <cstring>
class CCollisionEvent;
extern CCollisionEvent *g_Collisions;
static_assert(sizeof(uintptr_t) == 8, "This callback bridge requires x64 pointers.");

namespace
{
constexpr uint32_t kCssServerTimestamp = 0x6B219DE2;
constexpr uint32_t kCssServerImageSize = 0x008C0000;
constexpr uint32_t kCollisionEventObjectRva = 0x006A8E90;
constexpr size_t kCollisionEventObjectSize = 536;
constexpr uint32_t kCollisionEventVtableRvas[3] = { 0x0051DD40, 0x0051DDA0, 0x0051DDD0 };

bool IsExpectedCssServerBuild(HMODULE module)
{
    if (module == nullptr)
        return false;

    const auto base = reinterpret_cast<uintptr_t>(module);
    const auto *dos = reinterpret_cast<const IMAGE_DOS_HEADER *>(base);
    if (dos->e_magic != IMAGE_DOS_SIGNATURE || dos->e_lfanew <= 0)
        return false;

    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(base + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE ||
        nt->FileHeader.Machine != IMAGE_FILE_MACHINE_AMD64 ||
        nt->FileHeader.TimeDateStamp != kCssServerTimestamp ||
        nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC ||
        nt->OptionalHeader.SizeOfImage != kCssServerImageSize)
        return false;

    const auto &debug = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_DEBUG];
    if (debug.VirtualAddress == 0 || debug.Size < sizeof(IMAGE_DEBUG_DIRECTORY))
        return false;

    const auto *entries = reinterpret_cast<const IMAGE_DEBUG_DIRECTORY *>(base + debug.VirtualAddress);
    const size_t count = debug.Size / sizeof(IMAGE_DEBUG_DIRECTORY);
    static const GUID expectedGuid = {
        0xCCC4C509, 0x93AE, 0x470F,
        { 0x8E, 0x55, 0xC1, 0xA9, 0xC2, 0x86, 0x6D, 0x14 }
    };

    for (size_t i = 0; i < count; ++i)
    {
        if (entries[i].Type != IMAGE_DEBUG_TYPE_CODEVIEW ||
            entries[i].AddressOfRawData == 0 || entries[i].SizeOfData < 24)
            continue;

        struct CodeViewRecord
        {
            DWORD signature;
            GUID guid;
            DWORD age;
        };
        const auto *record = reinterpret_cast<const CodeViewRecord *>(base + entries[i].AddressOfRawData);
        if (record->signature == 0x53445352 && record->age == 44 &&
            std::memcmp(&record->guid, &expectedGuid, sizeof(expectedGuid)) == 0)
            return true;
    }
    return false;
}

constexpr uint32_t kFireOutputRva = 0x00164C00;
constexpr unsigned char kFireOutputPrologue[] = {
    0x48, 0x8B, 0xC4, 0x48, 0x89, 0x50, 0x10, 0x48, 0x89, 0x48, 0x08,
    0x41, 0x54, 0x41, 0x55, 0x41, 0x56, 0x41, 0x57, 0x48, 0x81, 0xEC,
    0xC8, 0x01, 0x00, 0x00, 0x4C, 0x8B, 0x71, 0x18, 0x45, 0x33, 0xED,
    0x4D, 0x8B, 0xF9, 0x4D, 0x8B, 0xE0, 0x4D, 0x85, 0xF6
};

bool ResolveEngineFireOutput(FireOutputFuncType *result)
{
    if (result == nullptr)
        return false;
    *result = nullptr;

    HMODULE server = GetModuleHandleA("server.dll");
    if (!IsExpectedCssServerBuild(server))
        return false;

    const uintptr_t base = reinterpret_cast<uintptr_t>(server);
    if (kFireOutputRva + sizeof(kFireOutputPrologue) > kCssServerImageSize)
        return false;

    const auto *function = reinterpret_cast<const unsigned char *>(base + kFireOutputRva);
    if (std::memcmp(function, kFireOutputPrologue, sizeof(kFireOutputPrologue)) != 0)
        return false;

    const auto *dos = reinterpret_cast<const IMAGE_DOS_HEADER *>(base);
    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(base + dos->e_lfanew);
    const IMAGE_SECTION_HEADER *section = IMAGE_FIRST_SECTION(nt);
    uintptr_t textStart = 0;
    size_t textSize = 0;
    for (unsigned i = 0; i < nt->FileHeader.NumberOfSections; ++i, ++section)
    {
        if (std::strncmp(reinterpret_cast<const char *>(section->Name), ".text", 5) == 0 &&
            (section->Characteristics & IMAGE_SCN_MEM_EXECUTE) != 0)
        {
            textStart = base + section->VirtualAddress;
            textSize = section->Misc.VirtualSize;
            break;
        }
    }
    if (textStart == 0 || textSize < sizeof(kFireOutputPrologue))
        return false;

    size_t matches = 0;
    uintptr_t match = 0;
    for (size_t offset = 0; offset + sizeof(kFireOutputPrologue) <= textSize; ++offset)
    {
        const auto *candidate = reinterpret_cast<const unsigned char *>(textStart + offset);
        if (std::memcmp(candidate, kFireOutputPrologue, sizeof(kFireOutputPrologue)) == 0)
        {
            ++matches;
            match = reinterpret_cast<uintptr_t>(candidate);
        }
    }

    if (matches != 1 || match != base + kFireOutputRva)
        return false;

    *result = reinterpret_cast<FireOutputFuncType>(base + kFireOutputRva);
    return true;
}

bool ResolveEngineCollisionEvent(CCollisionEvent **result)
{
    if (result == nullptr)
        return false;
    *result = nullptr;

    HMODULE server = GetModuleHandleA("server.dll");
    if (!IsExpectedCssServerBuild(server))
        return false;

    const uintptr_t base = reinterpret_cast<uintptr_t>(server);
    auto *object = reinterpret_cast<CCollisionEvent *>(base + kCollisionEventObjectRva);
    if (kCollisionEventObjectRva + kCollisionEventObjectSize > kCssServerImageSize)
        return false;

    const auto *vptrs = reinterpret_cast<const uintptr_t *>(object);
    for (size_t i = 0; i < 3; ++i)
    {
        if (vptrs[i] != base + kCollisionEventVtableRvas[i])
            return false;
    }

    // The same three-vptr signature must be unique in the server's writable data section.
    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(base +
        reinterpret_cast<const IMAGE_DOS_HEADER *>(base)->e_lfanew);
    const IMAGE_SECTION_HEADER *section = IMAGE_FIRST_SECTION(nt);
    uintptr_t dataStart = 0;
    size_t dataSize = 0;
    for (unsigned i = 0; i < nt->FileHeader.NumberOfSections; ++i, ++section)
    {
        if (std::strncmp(reinterpret_cast<const char *>(section->Name), ".data", 5) == 0)
        {
            dataStart = base + section->VirtualAddress;
            dataSize = section->Misc.VirtualSize;
            break;
        }
    }
    if (dataStart == 0 || dataSize < kCollisionEventObjectSize)
        return false;

    size_t matches = 0;
    uintptr_t match = 0;
    for (size_t offset = 0; offset + 3 * sizeof(uintptr_t) <= dataSize; offset += alignof(uintptr_t))
    {
        const auto *candidate = reinterpret_cast<const uintptr_t *>(dataStart + offset);
        if (candidate[0] == base + kCollisionEventVtableRvas[0] &&
            candidate[1] == base + kCollisionEventVtableRvas[1] &&
            candidate[2] == base + kCollisionEventVtableRvas[2])
        {
            ++matches;
            match = reinterpret_cast<uintptr_t>(candidate);
        }
    }
    if (matches != 1 || match != reinterpret_cast<uintptr_t>(object))
        return false;

    *result = object;
    return true;
}

bool MonsterPhysIsInCallback()
{
    IPhysicsEnvironment *environment = iphysics ? iphysics->GetActiveEnvironmentByIndex(0) : nullptr;
    return (environment != nullptr && environment->IsInSimulation()) ||
           (g_Collisions != nullptr && *reinterpret_cast<const int *>(reinterpret_cast<const uintptr_t>(g_Collisions) + 0x208) > 0);
}
} // namespace
#endif
'@
if (-not $entityManager.Contains($collisionHeader)) {
    throw "Could not locate the CEntityManager RTTI include for the x64 collision bridge."
}
$entityManager = $entityManager.Replace($collisionHeader, $collisionHeaderReplacement)

$oldPhysicsCallback = @'
	if (!pConfig->GetMemSig("PhysIsInCallback", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "PhysIsInCallback");
		return false;
	}

	PhysIsInCallback = (PhysIsInCallbackFuncType)addr;
'@
$newPhysicsCallback = @'
#if defined(_WIN64)
	if (!ResolveEngineCollisionEvent(&g_Collisions))
	{
		g_pSM->LogError(myself, "[CENTITY] This CS:S server.dll does not match the validated x64 CCollisionEvent layout.");
		return false;
	}
	PhysIsInCallback = &MonsterPhysIsInCallback;
#else
	if (!pConfig->GetMemSig("PhysIsInCallback", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "PhysIsInCallback");
		return false;
	}
	PhysIsInCallback = (PhysIsInCallbackFuncType)addr;
#endif
'@
if (-not $entityManager.Contains($oldPhysicsCallback)) {
    throw "Could not locate the legacy PhysIsInCallback setup block."
}
$entityManager = $entityManager.Replace($oldPhysicsCallback, $newPhysicsCallback)
$oldFireOutputBlock = @'
	if (!pConfig->GetMemSig("FireOutput", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "FireOutput");
		return false;
	}

	FireOutputFunc = (FireOutputFuncType)addr;
'@
$newFireOutputBlock = @'
#if defined(_WIN64)
	if (!ResolveEngineFireOutput(&FireOutputFunc))
	{
		g_pSM->LogError(myself, "[CENTITY] This CS:S server.dll does not match the validated x64 FireOutput entry.");
		return false;
	}
#else
	if (!pConfig->GetMemSig("FireOutput", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "FireOutput");
		return false;
	}
	FireOutputFunc = (FireOutputFuncType)addr;
#endif
'@
if (-not $entityManager.Contains($oldFireOutputBlock)) {
    throw "Could not locate the legacy FireOutput gamedata setup block."
}
$entityManager = $entityManager.Replace($oldFireOutputBlock, $newFireOutputBlock)

Set-Content -LiteralPath $EntityManagerFile -Value $entityManager -Encoding utf8NoBOM

# The engine CCollisionEvent pointer is now established by the exact-build resolver
# before HelperFunction::Initialize; do not request its obsolete x86 global offset.
$SignFuncFile = Join-Path $NpcRoot "sign_func.cpp"
$sign = Get-Content -LiteralPath $SignFuncFile -Raw
$oldCollisionGlobal = [string][char]9 + 'GET_VARIABLE(g_Collisions, CCollisionEvent *);'
$newCollisionGlobal = @'
#if !defined(_WIN64)
	GET_VARIABLE(g_Collisions, CCollisionEvent *);
#else
	if (g_Collisions == nullptr)
		return false;
#endif
'@
if (-not $sign.Contains($oldCollisionGlobal)) {
    throw "Could not locate HelperFunction::Initialize g_Collisions gamedata lookup."
}
$sign = $sign.Replace($oldCollisionGlobal, $newCollisionGlobal)
Set-Content -LiteralPath $SignFuncFile -Value $sign -Encoding utf8NoBOM

Set-Content -LiteralPath $EntityManagerFile -Value $entityManager -Encoding utf8NoBOM

# Fix additional pointer-width assumptions in shared CEntity helpers.
$NetworkVarFile = Join-Path $NpcRoot "CEntity\modify\networkvar.h"
$networkVar = Get-Content -LiteralPath $NetworkVarFile -Raw
if (-not $networkVar.Contains('#include "convar.h"')) {
    throw "Could not locate the networkvar.h include block."
}
if (-not $networkVar.Contains('#define MyOffsetOf( type, var ) ( (int)&((type*)0)->var )')) {
    throw "Could not locate the legacy MyOffsetOf pointer-to-int macro."
}
$networkVar = $networkVar.Replace('#include "convar.h"', '#include "convar.h"' + [Environment]::NewLine + '#include <cstdint>')
$networkVar = $networkVar.Replace(
    '#define MyOffsetOf( type, var ) ( (int)&((type*)0)->var )',
    '#define MyOffsetOf( type, var ) ( static_cast<int>(reinterpret_cast<std::uintptr_t>(&((type*)0)->var)) )')
Set-Content -LiteralPath $NetworkVarFile -Value $networkVar -Encoding utf8NoBOM

$AnimatingFile = Join-Path $NpcRoot "CEntity\Class\CAnimating.cpp"
$animating = Get-Content -LiteralPath $AnimatingFile -Raw
if (-not $animating.Contains('#include "CAnimating.h"')) {
    throw "Could not locate CAnimating.cpp include block."
}
if (-not $animating.Contains('return *reinterpret_cast<int*>((unsigned long)BaseEntity() + offs);')) {
    throw "Could not locate the legacy CAnimating base-entity pointer cast."
}
$animating = $animating.Replace('#include "CAnimating.h"', '#include "CAnimating.h"' + [Environment]::NewLine + '#include <cstdint>')
$animating = $animating.Replace(
    'return *reinterpret_cast<int*>((unsigned long)BaseEntity() + offs);',
    'return *reinterpret_cast<int *>(reinterpret_cast<std::uintptr_t>(BaseEntity()) + static_cast<std::intptr_t>(offs));')
Set-Content -LiteralPath $AnimatingFile -Value $animating -Encoding utf8NoBOM

$PropVehicleFile = Join-Path $NpcRoot "CEntity\Class\CPropVehicle.cpp"
$propVehicle = Get-Content -LiteralPath $PropVehicleFile -Raw
if (-not $propVehicle.Contains('#include "CPropVehicle.h"')) {
    throw "Could not locate CPropVehicle.cpp include block."
}
if (-not $propVehicle.Contains('CBaseHandle myRef((unsigned long)pData);') -or
    -not $propVehicle.Contains('timersys->CreateTimer(&sFixTimer, 1.0f, (void*) myRef, TIMER_FLAG_NO_MAPCHANGE);')) {
    throw "Could not locate the CPropVehicle timer handle casts."
}
$propVehicle = $propVehicle.Replace('#include "CPropVehicle.h"', '#include "CPropVehicle.h"' + [Environment]::NewLine + '#include <cstdint>')
$propVehicle = $propVehicle.Replace(
    'CBaseHandle myRef((unsigned long)pData);',
    'CBaseHandle myRef(static_cast<int>(static_cast<std::uint32_t>(reinterpret_cast<std::uintptr_t>(pData))));')
$propVehicle = $propVehicle.Replace(
    'timersys->CreateTimer(&sFixTimer, 1.0f, (void*) myRef, TIMER_FLAG_NO_MAPCHANGE);',
    'timersys->CreateTimer(&sFixTimer, 1.0f, reinterpret_cast<void *>(static_cast<std::intptr_t>(myRef.ToInt())), TIMER_FLAG_NO_MAPCHANGE);')
Set-Content -LiteralPath $PropVehicleFile -Value $propVehicle -Encoding utf8NoBOM

# Correct the upstream Windows vtable protection range. Its old length
# expression was offset * pointer_size, which becomes zero for slot 0 and
# modifies protection from the table start instead of the target slot.
$VTableHookFile = Join-Path $NpcRoot "CEntity\vtablehook.cpp"
$vtableHook = Get-Content -LiteralPath $VTableHookFile -Raw
$oldVTablePatch = @'
#ifdef _WIN32
	DWORD oldProtect;
	VirtualProtect(vtable, offset * sizeof(void*), PAGE_EXECUTE_READWRITE, &oldProtect);
#else
'@
$newVTablePatch = @'
#ifdef _WIN32
	void **slot = &vtable[offset];
	DWORD oldProtect = 0;
	if (!VirtualProtect(slot, sizeof(void *), PAGE_EXECUTE_READWRITE, &oldProtect))
		return old_method;
#else
'@
$oldVTableRestore = @'
#ifdef _WIN32
	DWORD dummy;
	VirtualProtect(vtable, offset * sizeof(void*), oldProtect, &dummy);
#else
'@
$newVTableRestore = @'
#ifdef _WIN32
	DWORD ignored = 0;
	VirtualProtect(slot, sizeof(void *), oldProtect, &ignored);
#else
'@
if (-not $vtableHook.Contains($oldVTablePatch) -or -not $vtableHook.Contains($oldVTableRestore)) {
    throw "Could not locate the legacy Windows vtable protection blocks."
}
$vtableHook = $vtableHook.Replace($oldVTablePatch, $newVTablePatch)
$vtableHook = $vtableHook.Replace($oldVTableRestore, $newVTableRestore)
Set-Content -LiteralPath $VTableHookFile -Value $vtableHook -Encoding utf8NoBOM

# MSVC's equivalent of GCC's diagnostic-only __PRETTY_FUNCTION__ token.
$AmmoCrateFile = Join-Path $NpcRoot "Custom\item_ammo_crate.cpp"
$ammoCrate = Get-Content -LiteralPath $AmmoCrateFile -Raw
if ($ammoCrate.Contains("__PRETTY_FUNCTION__")) {
    $ammoCrate = $ammoCrate.Replace("__PRETTY_FUNCTION__", "__FUNCSIG__")
    Set-Content -LiteralPath $AmmoCrateFile -Value $ammoCrate -Encoding utf8NoBOM
}

# C++20 made "concept" a reserved keyword. The 2011 NPC source uses this
# identifier in speech/behavior parameters and locals. Rename the token in
# the generated source copy so the C++23 SafetyHook dependency can compile.
$conceptFilesChanged = 0
foreach ($sourceFile in (Get-ChildItem -Path $NpcRoot -Recurse -File -Include *.cpp,*.h)) {
    $sourceText = [System.IO.File]::ReadAllText($sourceFile.FullName)
    if ([string]::IsNullOrEmpty($sourceText)) { continue }
    $updatedText = [regex]::Replace($sourceText, '\bconcept\b', 'conceptId')
    if ($updatedText -ne $sourceText) {
        Set-Content -LiteralPath $sourceFile.FullName -Value $updatedText -Encoding utf8NoBOM
        $conceptFilesChanged++
    }
}
if ($conceptFilesChanged -eq 0) {
    throw "Could not locate any legacy 'concept' identifiers in the upstream C++ sources."
}

# The x64 HL2SDK defines the pointer-sized task-failure type in ai_task.h.
# Both legacy headers independently redeclare it as int; remove both copies and
# include the SDK definition before CAI_Component first uses the type.
$AiComponentFile = Join-Path $NpcRoot "CEntity\AI\CAI_component.h"
$aiComponent = Get-Content -LiteralPath $AiComponentFile -Raw
$componentAlias = "typedef int AI_TaskFailureCode_t;"
if (-not $aiComponent.Contains($componentAlias)) {
    throw "Could not find the legacy task-failure typedef in CAI_component.h."
}
$aiComponent = $aiComponent.Replace($componentAlias, "// Use AI_TaskFailureCode_t from the x64 HL2SDK.")
$aiHullInclude = '#include <ai_hull.h>'
if (-not $aiComponent.Contains($aiHullInclude)) {
    throw "Could not find the ai_hull.h include in CAI_component.h."
}
if (-not $aiComponent.Contains('#include "ai_task.h"')) {
    $aiComponent = $aiComponent.Replace($aiHullInclude, $aiHullInclude + [Environment]::NewLine + '#include "ai_task.h"')
}
Set-Content -LiteralPath $AiComponentFile -Value $aiComponent -Encoding utf8NoBOM

$AiNavigatorFile = Join-Path $NpcRoot "CEntity\AI\CAI_Navigator.h"
$aiNavigator = Get-Content -LiteralPath $AiNavigatorFile -Raw
if (-not $aiNavigator.Contains($componentAlias)) {
    throw "Could not find the legacy task-failure typedef in CAI_Navigator.h."
}
$aiNavigator = $aiNavigator.Replace($componentAlias, "// Use AI_TaskFailureCode_t from CAI_component.h.")
Set-Content -LiteralPath $AiNavigatorFile -Value $aiNavigator -Encoding utf8NoBOM

# Replace the removed legacy SourceMod header name with its current equivalent.
$WeaponReplaceFile = Join-Path $NpcRoot "Custom\weapon_replace.cpp"
$weaponReplace = Get-Content -LiteralPath $WeaponReplaceFile -Raw
if (-not $weaponReplace.Contains('#include "sm_stringhashmap.h"')) {
    throw "Could not locate the legacy sm_stringhashmap.h include."
}
$weaponReplace = $weaponReplace.Replace('#include "sm_stringhashmap.h"', '#include "sm_hashmap.h"')
Set-Content -LiteralPath $WeaponReplaceFile -Value $weaponReplace -Encoding utf8NoBOM

# The x64 HL2SDK uses strong, pointer-sized string_t. The legacy framework
# assertion only applies to the 32-bit weak-string_t configuration.
$CutilSource = Join-Path $NpcRoot "CEntity\cutil.cpp"
$cutilText = Get-Content -LiteralPath $CutilSource -Raw
$oldStringAssert = "COMPILE_TIME_ASSERT( sizeof(string_t) == sizeof(int) );"
if (-not $cutilText.Contains($oldStringAssert)) {
    throw "Could not find the legacy string_t size assertion."
}
$cutilText = $cutilText.Replace($oldStringAssert, "// string_t is pointer-sized in the x64 SDK.")
Set-Content -LiteralPath $CutilSource -Value $cutilText -Encoding utf8NoBOM

# Match the current SDK's by-value IGameMovement API.
$GameMovementHeader = Join-Path $NpcRoot "CEntity\gamemovement.h"
$movementText = Get-Content -LiteralPath $GameMovementHeader -Raw
$tab = [char]9
foreach ($method in @("GetPlayerMins", "GetPlayerMaxs", "GetPlayerViewOffset")) {
    $old = "virtual Vector&" + $tab + $method
    $new = "virtual Vector" + $tab + $method
    if (-not $movementText.Contains($old)) {
        throw "Could not find legacy CGameMovement::$method declaration."
    }
    $movementText = $movementText.Replace($old, $new)
}
Set-Content -LiteralPath $GameMovementHeader -Value $movementText -Encoding utf8NoBOM

# A missing CEntity sound-emission origin must return a Vector, not integer NULL.
# Convert legacy fake handles explicitly when comparing or storing against typed handles.
$CombatCharacterSource = Join-Path $NpcRoot "CEntity\Class\CCombatCharacter.cpp"
$combatText = Get-Content -LiteralPath $CombatCharacterSource -Raw
$oldActiveWeaponCompare = "if ( pWeapon == m_hActiveWeapon )"
$newActiveWeaponCompare = "if ( pWeapon == m_hActiveWeapon.ptr->Get() )"
if (-not $combatText.Contains($oldActiveWeaponCompare)) {
    throw "Could not locate the fake-handle comparison in CCombatCharacter::Weapon_Detach."
}
$combatText = $combatText.Replace($oldActiveWeaponCompare, $newActiveWeaponCompare)
Set-Content -LiteralPath $CombatCharacterSource -Value $combatText -Encoding utf8NoBOM

$TriggerSource = Join-Path $NpcRoot "CEntity\Class\CTrigger.cpp"
$triggerText = Get-Content -LiteralPath $TriggerSource -Raw
$triggerPattern = 'CFakeHandle\s+hOther;\s*hOther\.Set\(\(pOther\)\?pOther->BaseEntity\(\):NULL\);\s*return\s*\(\s*m_hTouchingEntities->Find\(\s*hOther\s*\)\s*!=\s*m_hTouchingEntities->InvalidIndex\(\)\s*\);'
$triggerMatches = [regex]::Matches($triggerText, $triggerPattern)
if ($triggerMatches.Count -ne 1) {
    throw "Expected exactly one CFakeHandle lookup in CTrigger::IsTouching; found $($triggerMatches.Count)."
}
$newTriggerHandle = @'
    EHANDLE hOther;
    hOther.Set((pOther)?pOther->BaseEntity():NULL);
    return ( m_hTouchingEntities->Find( hOther ) != m_hTouchingEntities->InvalidIndex() );
'@
$triggerText = [regex]::Replace($triggerText, $triggerPattern, $newTriggerHandle)
Set-Content -LiteralPath $TriggerSource -Value $triggerText -Encoding utf8NoBOM

$EntitySource = Join-Path $NpcRoot "CEntity\CEntity.cpp"
$entityText = Get-Content -LiteralPath $EntitySource -Raw
$oldVectorNull = "RETURN_META_VALUE(MRES_IGNORED, NULL);"
if (-not $entityText.Contains($oldVectorNull)) {
    throw "Could not find the null Vector return in InternalGetSoundEmissionOrigin."
}
$entityText = $entityText.Replace($oldVectorNull, "RETURN_META_VALUE(MRES_IGNORED, vec3_origin);")
Set-Content -LiteralPath $EntitySource -Value $entityText -Encoding utf8NoBOM

# Fix the pointer-returning gamedata helper and make its relative-call decode x64-safe.
$SignFuncSource = Join-Path $NpcRoot "sign_func.cpp"
$signText = Get-Content -LiteralPath $SignFuncSource -Raw
$variableStart = $signText.IndexOf("static void* GetVariableViaGameConf")
$variableEnd = $signText.IndexOf("void HelperFunction::", $variableStart)
if ($variableStart -lt 0 -or $variableEnd -le $variableStart) {
    throw "Could not isolate GetVariableViaGameConf for the x64 return fix."
}
$variableBlock = $signText.Substring($variableStart, $variableEnd - $variableStart)
if (-not $variableBlock.Contains("return false;")) {
    throw "Could not find the invalid bool return in GetVariableViaGameConf."
}
$variableBlock = $variableBlock.Replace("return false;", "return nullptr;")
$signText = $signText.Substring(0, $variableStart) + $variableBlock + $signText.Substring($variableEnd)
$oldGameRulesAddress = "my_g_pGameRules = *reinterpret_cast<void ***>(addr + offset);"
$newGameRulesAddress = "my_g_pGameRules = *reinterpret_cast<void ***>(reinterpret_cast<unsigned char *>(addr) + offset);"
if (-not $signText.Contains($oldGameRulesAddress)) {
    throw "Could not find the legacy void-pointer arithmetic in FindGameRules."
}
$signText = $signText.Replace($oldGameRulesAddress, $newGameRulesAddress)

if (-not $signText.Contains("#include <cstdint>")) {
    $signText = "#include <cstdint>" + [Environment]::NewLine + $signText
}
Set-Content -LiteralPath $SignFuncSource -Value $signText -Encoding utf8NoBOM

# Keep the packed AI sight iterator token 32-bit. It is an opaque 4-byte
# scratch value, not an address; the old POINTER_HANDLE definition grows on x64.
$SensesHeader = Join-Path $NpcRoot "CEntity\AI\CAI_senses.h"
$sensesText = Get-Content -LiteralPath $SensesHeader -Raw
$oldSightHandle = "DECLARE_POINTER_HANDLE( AISightIter_t );"
if (-not $sensesText.Contains($oldSightHandle)) {
    throw "Could not locate AISightIter_t pointer-handle declaration."
}
$sensesText = $sensesText.Replace($oldSightHandle, "typedef int AISightIter_t;")
Set-Content -LiteralPath $SensesHeader -Value $sensesText -Encoding utf8NoBOM

# CAI_ResponseSystem uses CStringPool from the engine game-string pool header.
$ResponseSource = Join-Path $NpcRoot "CEntity\AI\CAI_ResponseSystem.cpp"
$responseText = Get-Content -LiteralPath $ResponseSource -Raw
if (-not $responseText.Contains('#include "tier1/stringpool.h"')) {
    $criteriaInclude = '#include "CAI_Criteria.h"'
    if (-not $responseText.Contains($criteriaInclude)) {
        throw "Could not find the CAI_Criteria include in CAI_ResponseSystem.cpp."
    }
    $responseText = $responseText.Replace($criteriaInclude, $criteriaInclude + [Environment]::NewLine + '#include "tier1/stringpool.h"')
}
Set-Content -LiteralPath $ResponseSource -Value $responseText -Encoding utf8NoBOM

# Scanner sound functions return string literals, so their declarations and
# definitions must be const-correct on MSVC.
$ScannerBaseHeader = Join-Path $NpcRoot "Monster\npc_basescanner.h"
$scannerBaseText = Get-Content -LiteralPath $ScannerBaseHeader -Raw
foreach ($method in @("GetScannerSoundPrefix", "GetEngineSound")) {
    $pattern = 'virtual\s+char\s*\*\s*' + $method
    $count = ([regex]::Matches($scannerBaseText, $pattern)).Count
    if ($count -ne 1) {
        throw "Expected one legacy char* $method declaration in npc_basescanner.h; found $count."
    }
    $scannerBaseText = [regex]::Replace($scannerBaseText, $pattern, "virtual const char *" + $method)
}
Set-Content -LiteralPath $ScannerBaseHeader -Value $scannerBaseText -Encoding utf8NoBOM

$ScannerHeader = Join-Path $NpcRoot "Monster\npc_scanner.h"
$scannerHeaderText = Get-Content -LiteralPath $ScannerHeader -Raw
foreach ($method in @("GetScannerSoundPrefix", "GetEngineSound")) {
    $pattern = 'char\s*\*\s*' + $method
    $count = ([regex]::Matches($scannerHeaderText, $pattern)).Count
    if ($count -ne 1) {
        throw "Expected one char* $method declaration in npc_scanner.h; found $count."
    }
    $scannerHeaderText = [regex]::Replace($scannerHeaderText, $pattern, "const char *" + $method)
}
Set-Content -LiteralPath $ScannerHeader -Value $scannerHeaderText -Encoding utf8NoBOM

$ScannerSource = Join-Path $NpcRoot "Monster\npc_scanner.cpp"
$scannerSourceText = Get-Content -LiteralPath $ScannerSource -Raw
foreach ($method in @("GetScannerSoundPrefix", "GetEngineSound")) {
    $pattern = 'char\s*\*\s*CNPC_CScanner::' + $method
    $count = ([regex]::Matches($scannerSourceText, $pattern)).Count
    if ($count -ne 1) {
        throw "Expected one char* CNPC_CScanner::$method definition; found $count."
    }
    $scannerSourceText = [regex]::Replace($scannerSourceText, $pattern, "const char *CNPC_CScanner::" + $method)
}
Set-Content -LiteralPath $ScannerSource -Value $scannerSourceText -Encoding utf8NoBOM

# Use the global C math declaration explicitly; MSVC does not expose
# std::atanf in this legacy source's include configuration.
$StalkerSource = Join-Path $NpcRoot "Monster\npc_stalker.cpp"
$stalkerText = Get-Content -LiteralPath $StalkerSource -Raw
if (-not $stalkerText.Contains("std::atanf(")) {
    throw "Could not find the legacy std::atanf call in npc_stalker.cpp."
}
$stalkerText = $stalkerText.Replace("std::atanf(", "::atanf(")
if (-not $stalkerText.Contains("#include <math.h>")) {
    $stalkerText = "#include <math.h>" + [Environment]::NewLine + $stalkerText
}
Set-Content -LiteralPath $StalkerSource -Value $stalkerText -Encoding utf8NoBOM

# The NPC-only build does not include CPropVehicle. Remove its optional
# vehicle-driver interaction paths, keeping ordinary melee/touch behavior.
$ZombieSource = Join-Path $NpcRoot "Monster\npc_basezombie.cpp"
$zombieText = Get-Content -LiteralPath $ZombieSource -Raw
$vehicleIncludePattern = '(?m)^[ \t]*#include\s+"CPropVehicle\.h"[ \t]*\r?\n'
$zombieText = [regex]::Replace($zombieText, $vehicleIncludePattern, '')
$zombiePattern = 'CEntity \*CEnemy = GetEnemy\(\);.*?\r?\n\t\t\}'
$zombieMatches = [regex]::Matches($zombieText, $zombiePattern, [System.Text.RegularExpressions.RegexOptions]::Singleline)
if ($zombieMatches.Count -ne 1) {
    throw "Expected exactly one zombie vehicle-driver branch; found $($zombieMatches.Count)."
}
$zombieText = [regex]::Replace(
    $zombieText,
    $zombiePattern,
    "// Vehicle-driver damage forwarding is omitted from this NPC-only build.",
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
if ($zombieText.Contains("CE_CPropVehicleDriveable")) {
    throw "A CE_CPropVehicleDriveable reference remains in npc_basezombie.cpp after pruning."
}

# Remove the now-unused driver bookkeeping and the post-hit driver damage check.
$driverDeclarations = '(?m)^[ \t]*int iDriverInitialHealth = -1;\r?\n[ \t]*CEntity \*pDriver = NULL;\r?\n'
if (([regex]::Matches($zombieText, $driverDeclarations)).Count -ne 1) {
    throw "Could not isolate the optional zombie vehicle-driver local variables."
}
$zombieText = [regex]::Replace($zombieText, $driverDeclarations, '')
$driverDamageCheck = '(?s)\tif \( pDriver && iDriverInitialHealth != pDriver->GetHealth\(\) \)\s*\{\s*pHurt = pDriver;\s*\}'
if (([regex]::Matches($zombieText, $driverDamageCheck)).Count -ne 1) {
    throw "Could not isolate the optional zombie vehicle-driver damage check."
}
$zombieText = [regex]::Replace($zombieText, $driverDamageCheck, "// Vehicle-driver damage forwarding is omitted from this NPC-only build.")
Set-Content -LiteralPath $ZombieSource -Value $zombieText -Encoding utf8NoBOM

$AntlionSource = Join-Path $NpcRoot "Monster\npc_antlion.cpp"
$antlionText = Get-Content -LiteralPath $AntlionSource -Raw
$antlionText = [regex]::Replace($antlionText, $vehicleIncludePattern, '')
$antlionStart = $antlionText.IndexOf("if ( pPlayer && pPlayer->IsInAVehicle() )")
$antlionEnd = $antlionText.IndexOf("BaseClass::Touch( pOther );", $antlionStart)
if ($antlionStart -lt 0 -or $antlionEnd -le $antlionStart) {
    throw "Could not isolate the antlion vehicle-collision behavior."
}
$antlionEndLineStart = $antlionText.LastIndexOf([Environment]::NewLine, $antlionEnd)
if ($antlionEndLineStart -lt 0) {
    throw "Could not find the BaseClass::Touch line start in npc_antlion.cpp."
}
$antlionEndLineStart += [Environment]::NewLine.Length
$antlionText = $antlionText.Substring(0, $antlionStart) +
    "// Vehicle collision handling is omitted from this NPC-only build." +
    [Environment]::NewLine + [Environment]::NewLine +
    $antlionText.Substring($antlionEndLineStart)
Set-Content -LiteralPath $AntlionSource -Value $antlionText -Encoding utf8NoBOM

# The 2026 CSS SDK made several CStudioHdr accessors non-const. The NPC
# framework owns equivalent implementations; keep their legacy const API
# without changing object layout or the virtual table.
$StudioHeaderPath = Join-Path $Hl2SdkRoot "public\studio.h"
$studioHeader = Get-Content -LiteralPath $StudioHeaderPath -Raw
$studioClassMatch = [regex]::Match($studioHeader, 'class\s+CStudioHdr\s*\{')
if (-not $studioClassMatch.Success) {
    throw "Could not locate the CStudioHdr class in studio.h."
}
$studioClassStart = $studioClassMatch.Index
$studioClassTail = $studioHeader.Substring($studioClassStart)
$classEndMatch = [regex]::Match($studioClassTail, '(?m)^\};\s*$')
if (-not $classEndMatch.Success) {
    throw "Could not locate the end of CStudioHdr in studio.h."
}
$studioClassLength = $classEndMatch.Index + $classEndMatch.Length
$studioClassText = $studioClassTail.Substring(0, $studioClassLength)
$studioHeaderPrefix = $studioHeader.Substring(0, $studioClassStart)
$studioHeaderSuffix = $studioClassTail.Substring($studioClassLength)

$studioHeaderPatches = @(
    @{ Pattern = 'mstudioanimdesc_t\s*&pAnimdesc\(\s*int i\s*\);'; Replacement = 'mstudioanimdesc_t &pAnimdesc( int i ) const;' },
    @{ Pattern = 'mstudioseqdesc_t\s*&pSeqdesc\(\s*int iSequence\s*\);'; Replacement = 'mstudioseqdesc_t &pSeqdesc( int iSequence ) const;' },
    @{ Pattern = 'const mstudioattachment_t\s*&pAttachment\(\s*int i\s*\);'; Replacement = 'const mstudioattachment_t &pAttachment( int i ) const;' },
    @{ Pattern = 'int\s+GetAttachmentBone\(\s*int i\s*\);'; Replacement = 'int GetAttachmentBone( int i ) const;' },
    @{ Pattern = 'int\s+EntryNode\(\s*int iSequence\s*\);'; Replacement = 'int EntryNode( int iSequence ) const;' },
    @{ Pattern = 'int\s+ExitNode\(\s*int iSequence\s*\);'; Replacement = 'int ExitNode( int iSequence ) const;' },
    @{ Pattern = 'char\s*\*pszNodeName\(\s*int iNode\s*\);'; Replacement = 'const char *pszNodeName( int iNode ) const;' },
    @{ Pattern = 'const studiohdr_t\s*\*GroupStudioHdr\(\s*int group\s*\);'; Replacement = 'const studiohdr_t *GroupStudioHdr( int group ) const;' },
    @{ Pattern = 'const mstudioposeparamdesc_t\s*&pPoseParameter\(\s*int i\s*\);'; Replacement = 'const mstudioposeparamdesc_t &pPoseParameter( int i ) const;' }
)
foreach ($patch in $studioHeaderPatches) {
    $matches = [regex]::Matches($studioClassText, $patch.Pattern)
    if ($matches.Count -ne 1) {
        throw "Expected exactly one CStudioHdr declaration for pattern $($patch.Pattern); found $($matches.Count)."
    }
    $studioClassText = [regex]::Replace($studioClassText, $patch.Pattern, $patch.Replacement)
}
$studioHeader = $studioHeaderPrefix + $studioClassText + $studioHeaderSuffix
Set-Content -LiteralPath $StudioHeaderPath -Value $studioHeader -Encoding utf8NoBOM

# Sanity check: no IA-32 detour engine or Linux-only build flags should remain.
if ($cmake -match 'asm/asm\.c|(?m)^\s*CDetour/detours\.cpp|\-m32|\-msse|\-Wl,|error\(fixme\)') {
    throw "Legacy 32-bit/Linux compiler or detour configuration remains in patched CMakeLists.txt."
}
if ($cmake -notmatch 'public/CDetour/detours\.cpp') {
    throw "CMake did not switch to SourceMod's x64-safe CDetour implementation."
}

Write-Host "Configuring Monster native port for Windows x64..." -ForegroundColor Cyan
cmake -S $NpcRoot -B $BuildRoot -G "Visual Studio 17 2022" -A x64
if ($LASTEXITCODE -ne 0) { throw "CMake configuration failed (exit $LASTEXITCODE)." }

Write-Host "Compiling Monster native extension..." -ForegroundColor Cyan
cmake --build $BuildRoot --config Release --parallel
if ($LASTEXITCODE -ne 0) { throw "Native extension compilation failed (exit $LASTEXITCODE)." }

$Dll = Join-Path $BuildRoot "package\addons\sourcemod\extensions\x64\monster.ext.dll"
if (-not (Test-Path $Dll)) {
    throw "Expected x64 DLL not found: $Dll"
}
Write-Host "SUCCESS: $Dll" -ForegroundColor Green
Write-Host "IMPORTANT: this experimental build refuses runtime startup until x64 gamedata is validated." -ForegroundColor Yellow

$testSignatureMatches = [regex]::Matches($extension, $testSignaturePattern)
if ($testSignatureMatches.Count -ne 1) {
    throw "Expected one upstream TEST_SIGNATURE define; found $($testSignatureMatches.Count)."
}
$testSignatureReplacement = @'
#if defined(_WIN64)
#define TEST_SIGNATURE 0
#else
#define TEST_SIGNATURE 1
#endif
'@
$extension = [regex]::Replace($extension, $testSignaturePattern, $testSignatureReplacement, 1)


# Never run legacy 32-bit gamedata or engine hooks on a 64-bit server.
# This artifact is a compile milestone only, not a live-use extension.
$loadMarker = "bool Monster::SDK_OnLoad(char *error, size_t maxlength, bool late)"
$loadIndex = $extension.IndexOf($loadMarker)
if ($loadIndex -lt 0) {
    throw "Could not locate Monster::SDK_OnLoad in extension.cpp."
}
$bodyIndex = $extension.IndexOf("{", $loadIndex)
if ($bodyIndex -lt 0) {
    throw "Could not locate Monster::SDK_OnLoad body."
}
$guard = @'
{
#if defined(_WIN64)
	g_pSM->Format(error, maxlength,
		"Monster Windows x64 port is compile-only: validated CS:S x64 gamedata is not available yet.");
	return false;
#endif
'@
$extension = $extension.Substring(0, $bodyIndex) + $guard + $extension.Substring($bodyIndex + 1)
Set-Content -LiteralPath $ExtensionFile -Value $extension -Encoding utf8NoBOM

# Replace two legacy DWORD-relative-call calculations with pointer-width
# arithmetic. Their x64 signatures still need to be generated and tested.
$SignFuncFile = Join-Path $NpcRoot "sign_func.cpp"
$sign = Get-Content -LiteralPath $SignFuncFile -Raw
$signHeader = @'
#include "sign_func.h"
#include <cstdint>
'@
$sign = $sign.Replace('#include "sign_func.h"', $signHeader)

$oldSound = @'
	DWORD pGetSoundCtrl_Call;
	if(!g_pGameConf->GetMemSig("g_SoundController", (void**)&pGetSoundCtrl_Call))
'@
$newSound = @'
	void *pGetSoundCtrl_Call = nullptr;
	if(!g_pGameConf->GetMemSig("g_SoundController", &pGetSoundCtrl_Call))
'@
if (-not $sign.Contains($oldSound)) { throw "Could not locate SoundController DWORD pointer." }
$sign = $sign.Replace($oldSound, $newSound)

$oldSoundCalc = @'
	pGetSoundCtrl_Call += pGetSoundCtrl_Offs; // point to call offset E8 >?? ?? ?? ??<
	DWORD dwJmpOffs = *(DWORD*)pGetSoundCtrl_Call;
	GetSoundCtrler_t getSoundController = (GetSoundCtrler_t)(pGetSoundCtrl_Call + 4 + dwJmpOffs);
'@
$newSoundCalc = @'
	uintptr_t callSite = reinterpret_cast<uintptr_t>(pGetSoundCtrl_Call) + static_cast<uintptr_t>(pGetSoundCtrl_Offs);
	int32_t relativeCall = *reinterpret_cast<int32_t *>(callSite);
	GetSoundCtrler_t getSoundController = reinterpret_cast<GetSoundCtrler_t>(
		callSite + sizeof(relativeCall) + static_cast<intptr_t>(relativeCall));
'@
if (-not $sign.Contains($oldSoundCalc)) { throw "Could not locate SoundController rel32 calculation." }
$sign = $sign.Replace($oldSoundCalc, $newSoundCalc)

$oldThink = @'
		DWORD call_ptr;
		if(!g_pGameConf->GetMemSig("SimThink_EntityChanged_cdecl", (void**)&call_ptr))
'@
$newThink = @'
		void *call_ptr = nullptr;
		if(!g_pGameConf->GetMemSig("SimThink_EntityChanged_cdecl", &call_ptr))
'@
if (-not $sign.Contains($oldThink)) { throw "Could not locate SimThink DWORD pointer." }
$sign = $sign.Replace($oldThink, $newThink)

$oldThinkCalc = @'
		call_ptr += call_offs;
		DWORD dwJmpOffs = *(DWORD*)call_ptr;
		func = (func_t)(call_ptr + 4 + dwJmpOffs);
'@
$newThinkCalc = @'
		uintptr_t callSite = reinterpret_cast<uintptr_t>(call_ptr) + static_cast<uintptr_t>(call_offs);
		int32_t relativeCall = *reinterpret_cast<int32_t *>(callSite);
		func = reinterpret_cast<func_t>(callSite + sizeof(relativeCall) + static_cast<intptr_t>(relativeCall));
'@
if (-not $sign.Contains($oldThinkCalc)) { throw "Could not locate SimThink rel32 calculation." }
$sign = $sign.Replace($oldThinkCalc, $newThinkCalc)
Set-Content -LiteralPath $SignFuncFile -Value $sign -Encoding utf8NoBOM

# SourcePawn runtime pointers are 64-bit on this target. The upstream %x /
# unsigned-int key truncates pointers and would collide on Win64.
$CustomManagerFile = Join-Path $NpcRoot "SM\CustomNpcManager.cpp"
$manager = Get-Content -LiteralPath $CustomManagerFile -Raw
$manager = [regex]::Replace($manager,
    'char v\[20\];\s*_snprintf\(v, sizeof\(v\), "%x", \(unsigned int\) the_sp\);',
    'char v[2 * sizeof(void *) + 3];' + [Environment]::NewLine + '	_snprintf(v, sizeof(v), "%p", static_cast<void *>(the_sp));')
$manager = [regex]::Replace($manager,
    'char v\[20\];\s*_snprintf\(v, sizeof\(v\), "%x", \(unsigned int\) npc->sp_runtime\);',
    'char v[2 * sizeof(void *) + 3];' + [Environment]::NewLine + '	_snprintf(v, sizeof(v), "%p", static_cast<void *>(npc->sp_runtime));')
if ($manager -match '\(unsigned int\)\s*(the_sp|npc->sp_runtime)') {
    throw "A 32-bit-truncating SourcePawn runtime pointer cast remains in CustomNpcManager.cpp."
}
Set-Content -LiteralPath $CustomManagerFile -Value $manager -Encoding utf8NoBOM

# CEntityManager also hashes vtable addresses as 32-bit unsigned integers.
$EntityManagerFile = Join-Path $NpcRoot "CEntity\CEntityManager.cpp"
$entityManager = Get-Content -LiteralPath $EntityManagerFile -Raw
$entityManager = [regex]::Replace($entityManager,
    'char vtable\[20\];\s*_snprintf\(vtable, sizeof\(vtable\), "%x", \(unsigned int\) \*\(void \*\*\)pEntity\);',
    'char vtable[2 * sizeof(void *) + 3];' + [Environment]::NewLine + '	_snprintf(vtable, sizeof(vtable), "%p", *(void **)pEntity);')
if ($entityManager -match '\(unsigned int\)\s*\*\(void \*\*\)pEntity') {
    throw "A 32-bit-truncating vtable pointer cast remains in CEntityManager.cpp."
}

# The new RTTI reader can reject invalid/incompatible object layouts. Make
# callers tolerate that result and fall back to the base CEntity wrapper.
$entityManager = [regex]::Replace($entityManager,
    '(?s)IType \*pType = GetType\(pEntity\);\s*IBaseType \*pBase = pType->GetBaseType\(\);\s*do\s*\{\s*const char \*classname = GetTypeName\(pBase->GetTypeInfo\(\)\);\s*value = pFactoryTrie\.retrieve\(classname\);\s*if \(value\)\s*\{\s*break;\s*\}\s*\}\s*while \(pBase->GetNumBaseClasses\(\) && \(pBase = pBase->GetBaseClass\(0\)\)\);\s*pType->Destroy\(\);',
@'
        IType *pType = GetType(pEntity);
        IBaseType *pBase = pType ? pType->GetBaseType() : nullptr;
        while (pBase != nullptr)
        {
            const char *classname = GetTypeName(pBase->GetTypeInfo());
            value = pFactoryTrie.retrieve(classname);
            if (value)
                break;
            pBase = pBase->GetNumBaseClasses() ? pBase->GetBaseClass(0) : nullptr;
        }
        if (pType)
            pType->Destroy();
'@)

$entityManager = [regex]::Replace($entityManager,
    '(?s)IType \*pType = GetType\(pInfo->BaseEntity\(\)\);\s*IBaseType \*pBase = pType->GetBaseType\(\);\s*do\s*\{\s*const char \*classname = GetTypeName\(pBase->GetTypeInfo\(\)\);\s*if\s*\(strcmp\(classname, name\) == 0\)\s*\{\s*count\+\+;\s*\}\s*\}\s*while \(pBase->GetNumBaseClasses\(\) && \(pBase = pBase->GetBaseClass\(0\)\)\);\s*pType->Destroy\(\);',
@'
        IType *pType = GetType(pInfo->BaseEntity());
        IBaseType *pBase = pType ? pType->GetBaseType() : nullptr;
        while (pBase != nullptr)
        {
            const char *classname = GetTypeName(pBase->GetTypeInfo());
            if (strcmp(classname, name) == 0)
                count++;
            pBase = pBase->GetNumBaseClasses() ? pBase->GetBaseClass(0) : nullptr;
        }
        if (pType)
            pType->Destroy();
'@)

if ($entityManager -match 'pType->GetBaseType\(\);\s*do\s*\{') {
    throw "An unguarded legacy RTTI traversal remains in CEntityManager.cpp."
}
# On Win64, replace the x86 PhysIsInCallback pattern with the exact-build RTTI-backed
# CCollisionEvent singleton discovered in the supplied CS:S server.dll. The helper
# validates PE/CodeView identity and the three engine vtables before exposing it.
$collisionHeader = '#include "rtti.h"'
$collisionHeaderReplacement = @'
#include "rtti.h"
#if defined(_WIN64)
#include <windows.h>
#include <cstring>
class CCollisionEvent;
extern CCollisionEvent *g_Collisions;
static_assert(sizeof(uintptr_t) == 8, "This callback bridge requires x64 pointers.");

namespace
{
constexpr uint32_t kCssServerTimestamp = 0x6B219DE2;
constexpr uint32_t kCssServerImageSize = 0x008C0000;
constexpr uint32_t kCollisionEventObjectRva = 0x006A8E90;
constexpr size_t kCollisionEventObjectSize = 536;
constexpr uint32_t kCollisionEventVtableRvas[3] = { 0x0051DD40, 0x0051DDA0, 0x0051DDD0 };

bool IsExpectedCssServerBuild(HMODULE module)
{
    if (module == nullptr)
        return false;

    const auto base = reinterpret_cast<uintptr_t>(module);
    const auto *dos = reinterpret_cast<const IMAGE_DOS_HEADER *>(base);
    if (dos->e_magic != IMAGE_DOS_SIGNATURE || dos->e_lfanew <= 0)
        return false;

    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(base + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE ||
        nt->FileHeader.Machine != IMAGE_FILE_MACHINE_AMD64 ||
        nt->FileHeader.TimeDateStamp != kCssServerTimestamp ||
        nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC ||
        nt->OptionalHeader.SizeOfImage != kCssServerImageSize)
        return false;

    const auto &debug = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_DEBUG];
    if (debug.VirtualAddress == 0 || debug.Size < sizeof(IMAGE_DEBUG_DIRECTORY))
        return false;

    const auto *entries = reinterpret_cast<const IMAGE_DEBUG_DIRECTORY *>(base + debug.VirtualAddress);
    const size_t count = debug.Size / sizeof(IMAGE_DEBUG_DIRECTORY);
    static const GUID expectedGuid = {
        0xCCC4C509, 0x93AE, 0x470F,
        { 0x8E, 0x55, 0xC1, 0xA9, 0xC2, 0x86, 0x6D, 0x14 }
    };

    for (size_t i = 0; i < count; ++i)
    {
        if (entries[i].Type != IMAGE_DEBUG_TYPE_CODEVIEW ||
            entries[i].AddressOfRawData == 0 || entries[i].SizeOfData < 24)
            continue;

        struct CodeViewRecord
        {
            DWORD signature;
            GUID guid;
            DWORD age;
        };
        const auto *record = reinterpret_cast<const CodeViewRecord *>(base + entries[i].AddressOfRawData);
        if (record->signature == 0x53445352 && record->age == 44 &&
            std::memcmp(&record->guid, &expectedGuid, sizeof(expectedGuid)) == 0)
            return true;
    }
    return false;
}

constexpr uint32_t kFireOutputRva = 0x00164C00;
constexpr unsigned char kFireOutputPrologue[] = {
    0x48, 0x8B, 0xC4, 0x48, 0x89, 0x50, 0x10, 0x48, 0x89, 0x48, 0x08,
    0x41, 0x54, 0x41, 0x55, 0x41, 0x56, 0x41, 0x57, 0x48, 0x81, 0xEC,
    0xC8, 0x01, 0x00, 0x00, 0x4C, 0x8B, 0x71, 0x18, 0x45, 0x33, 0xED,
    0x4D, 0x8B, 0xF9, 0x4D, 0x8B, 0xE0, 0x4D, 0x85, 0xF6
};

bool ResolveEngineFireOutput(FireOutputFuncType *result)
{
    if (result == nullptr)
        return false;
    *result = nullptr;

    HMODULE server = GetModuleHandleA("server.dll");
    if (!IsExpectedCssServerBuild(server))
        return false;

    const uintptr_t base = reinterpret_cast<uintptr_t>(server);
    if (kFireOutputRva + sizeof(kFireOutputPrologue) > kCssServerImageSize)
        return false;

    const auto *function = reinterpret_cast<const unsigned char *>(base + kFireOutputRva);
    if (std::memcmp(function, kFireOutputPrologue, sizeof(kFireOutputPrologue)) != 0)
        return false;

    const auto *dos = reinterpret_cast<const IMAGE_DOS_HEADER *>(base);
    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(base + dos->e_lfanew);
    const IMAGE_SECTION_HEADER *section = IMAGE_FIRST_SECTION(nt);
    uintptr_t textStart = 0;
    size_t textSize = 0;
    for (unsigned i = 0; i < nt->FileHeader.NumberOfSections; ++i, ++section)
    {
        if (std::strncmp(reinterpret_cast<const char *>(section->Name), ".text", 5) == 0 &&
            (section->Characteristics & IMAGE_SCN_MEM_EXECUTE) != 0)
        {
            textStart = base + section->VirtualAddress;
            textSize = section->Misc.VirtualSize;
            break;
        }
    }
    if (textStart == 0 || textSize < sizeof(kFireOutputPrologue))
        return false;

    size_t matches = 0;
    uintptr_t match = 0;
    for (size_t offset = 0; offset + sizeof(kFireOutputPrologue) <= textSize; ++offset)
    {
        const auto *candidate = reinterpret_cast<const unsigned char *>(textStart + offset);
        if (std::memcmp(candidate, kFireOutputPrologue, sizeof(kFireOutputPrologue)) == 0)
        {
            ++matches;
            match = reinterpret_cast<uintptr_t>(candidate);
        }
    }

    if (matches != 1 || match != base + kFireOutputRva)
        return false;

    *result = reinterpret_cast<FireOutputFuncType>(base + kFireOutputRva);
    return true;
}

bool ResolveEngineCollisionEvent(CCollisionEvent **result)
{
    if (result == nullptr)
        return false;
    *result = nullptr;

    HMODULE server = GetModuleHandleA("server.dll");
    if (!IsExpectedCssServerBuild(server))
        return false;

    const uintptr_t base = reinterpret_cast<uintptr_t>(server);
    auto *object = reinterpret_cast<CCollisionEvent *>(base + kCollisionEventObjectRva);
    if (kCollisionEventObjectRva + kCollisionEventObjectSize > kCssServerImageSize)
        return false;

    const auto *vptrs = reinterpret_cast<const uintptr_t *>(object);
    for (size_t i = 0; i < 3; ++i)
    {
        if (vptrs[i] != base + kCollisionEventVtableRvas[i])
            return false;
    }

    // The same three-vptr signature must be unique in the server's writable data section.
    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(base +
        reinterpret_cast<const IMAGE_DOS_HEADER *>(base)->e_lfanew);
    const IMAGE_SECTION_HEADER *section = IMAGE_FIRST_SECTION(nt);
    uintptr_t dataStart = 0;
    size_t dataSize = 0;
    for (unsigned i = 0; i < nt->FileHeader.NumberOfSections; ++i, ++section)
    {
        if (std::strncmp(reinterpret_cast<const char *>(section->Name), ".data", 5) == 0)
        {
            dataStart = base + section->VirtualAddress;
            dataSize = section->Misc.VirtualSize;
            break;
        }
    }
    if (dataStart == 0 || dataSize < kCollisionEventObjectSize)
        return false;

    size_t matches = 0;
    uintptr_t match = 0;
    for (size_t offset = 0; offset + 3 * sizeof(uintptr_t) <= dataSize; offset += alignof(uintptr_t))
    {
        const auto *candidate = reinterpret_cast<const uintptr_t *>(dataStart + offset);
        if (candidate[0] == base + kCollisionEventVtableRvas[0] &&
            candidate[1] == base + kCollisionEventVtableRvas[1] &&
            candidate[2] == base + kCollisionEventVtableRvas[2])
        {
            ++matches;
            match = reinterpret_cast<uintptr_t>(candidate);
        }
    }
    if (matches != 1 || match != reinterpret_cast<uintptr_t>(object))
        return false;

    *result = object;
    return true;
}

bool MonsterPhysIsInCallback()
{
    IPhysicsEnvironment *environment = iphysics ? iphysics->GetActiveEnvironmentByIndex(0) : nullptr;
    return (environment != nullptr && environment->IsInSimulation()) ||
           (g_Collisions != nullptr && *reinterpret_cast<const int *>(reinterpret_cast<const uintptr_t>(g_Collisions) + 0x208) > 0);
}
} // namespace
#endif
'@
if (-not $entityManager.Contains($collisionHeader)) {
    throw "Could not locate the CEntityManager RTTI include for the x64 collision bridge."
}
$entityManager = $entityManager.Replace($collisionHeader, $collisionHeaderReplacement)

$oldPhysicsCallback = @'
	if (!pConfig->GetMemSig("PhysIsInCallback", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "PhysIsInCallback");
		return false;
	}

	PhysIsInCallback = (PhysIsInCallbackFuncType)addr;
'@
$newPhysicsCallback = @'
#if defined(_WIN64)
	if (!ResolveEngineCollisionEvent(&g_Collisions))
	{
		g_pSM->LogError(myself, "[CENTITY] This CS:S server.dll does not match the validated x64 CCollisionEvent layout.");
		return false;
	}
	PhysIsInCallback = &MonsterPhysIsInCallback;
#else
	if (!pConfig->GetMemSig("PhysIsInCallback", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "PhysIsInCallback");
		return false;
	}
	PhysIsInCallback = (PhysIsInCallbackFuncType)addr;
#endif
'@
if (-not $entityManager.Contains($oldPhysicsCallback)) {
    throw "Could not locate the legacy PhysIsInCallback setup block."
}
$entityManager = $entityManager.Replace($oldPhysicsCallback, $newPhysicsCallback)
$oldFireOutputBlock = @'
	if (!pConfig->GetMemSig("FireOutput", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "FireOutput");
		return false;
	}

	FireOutputFunc = (FireOutputFuncType)addr;
'@
$newFireOutputBlock = @'
#if defined(_WIN64)
	if (!ResolveEngineFireOutput(&FireOutputFunc))
	{
		g_pSM->LogError(myself, "[CENTITY] This CS:S server.dll does not match the validated x64 FireOutput entry.");
		return false;
	}
#else
	if (!pConfig->GetMemSig("FireOutput", &addr) || addr == NULL)
	{
		g_pSM->LogError(myself, "[CENTITY] Couldn't find sig: %s.", "FireOutput");
		return false;
	}
	FireOutputFunc = (FireOutputFuncType)addr;
#endif
'@
if (-not $entityManager.Contains($oldFireOutputBlock)) {
    throw "Could not locate the legacy FireOutput gamedata setup block."
}
$entityManager = $entityManager.Replace($oldFireOutputBlock, $newFireOutputBlock)

Set-Content -LiteralPath $EntityManagerFile -Value $entityManager -Encoding utf8NoBOM

# The engine CCollisionEvent pointer is now established by the exact-build resolver
# before HelperFunction::Initialize; do not request its obsolete x86 global offset.
$SignFuncFile = Join-Path $NpcRoot "sign_func.cpp"
$sign = Get-Content -LiteralPath $SignFuncFile -Raw
$oldCollisionGlobal = [string][char]9 + 'GET_VARIABLE(g_Collisions, CCollisionEvent *);'
$newCollisionGlobal = @'
#if !defined(_WIN64)
	GET_VARIABLE(g_Collisions, CCollisionEvent *);
#else
	if (g_Collisions == nullptr)
		return false;
#endif
'@
if (-not $sign.Contains($oldCollisionGlobal)) {
    throw "Could not locate HelperFunction::Initialize g_Collisions gamedata lookup."
}
$sign = $sign.Replace($oldCollisionGlobal, $newCollisionGlobal)
Set-Content -LiteralPath $SignFuncFile -Value $sign -Encoding utf8NoBOM

Set-Content -LiteralPath $EntityManagerFile -Value $entityManager -Encoding utf8NoBOM

# Fix additional pointer-width assumptions in shared CEntity helpers.
$NetworkVarFile = Join-Path $NpcRoot "CEntity\modify\networkvar.h"
$networkVar = Get-Content -LiteralPath $NetworkVarFile -Raw
if (-not $networkVar.Contains('#include "convar.h"')) {
    throw "Could not locate the networkvar.h include block."
}
if (-not $networkVar.Contains('#define MyOffsetOf( type, var ) ( (int)&((type*)0)->var )')) {
    throw "Could not locate the legacy MyOffsetOf pointer-to-int macro."
}
$networkVar = $networkVar.Replace('#include "convar.h"', '#include "convar.h"' + [Environment]::NewLine + '#include <cstdint>')
$networkVar = $networkVar.Replace(
    '#define MyOffsetOf( type, var ) ( (int)&((type*)0)->var )',
    '#define MyOffsetOf( type, var ) ( static_cast<int>(reinterpret_cast<std::uintptr_t>(&((type*)0)->var)) )')
Set-Content -LiteralPath $NetworkVarFile -Value $networkVar -Encoding utf8NoBOM

$AnimatingFile = Join-Path $NpcRoot "CEntity\Class\CAnimating.cpp"
$animating = Get-Content -LiteralPath $AnimatingFile -Raw
if (-not $animating.Contains('#include "CAnimating.h"')) {
    throw "Could not locate CAnimating.cpp include block."
}
if (-not $animating.Contains('return *reinterpret_cast<int*>((unsigned long)BaseEntity() + offs);')) {
    throw "Could not locate the legacy CAnimating base-entity pointer cast."
}
$animating = $animating.Replace('#include "CAnimating.h"', '#include "CAnimating.h"' + [Environment]::NewLine + '#include <cstdint>')
$animating = $animating.Replace(
    'return *reinterpret_cast<int*>((unsigned long)BaseEntity() + offs);',
    'return *reinterpret_cast<int *>(reinterpret_cast<std::uintptr_t>(BaseEntity()) + static_cast<std::intptr_t>(offs));')
Set-Content -LiteralPath $AnimatingFile -Value $animating -Encoding utf8NoBOM

$PropVehicleFile = Join-Path $NpcRoot "CEntity\Class\CPropVehicle.cpp"
$propVehicle = Get-Content -LiteralPath $PropVehicleFile -Raw
if (-not $propVehicle.Contains('#include "CPropVehicle.h"')) {
    throw "Could not locate CPropVehicle.cpp include block."
}
if (-not $propVehicle.Contains('CBaseHandle myRef((unsigned long)pData);') -or
    -not $propVehicle.Contains('timersys->CreateTimer(&sFixTimer, 1.0f, (void*) myRef, TIMER_FLAG_NO_MAPCHANGE);')) {
    throw "Could not locate the CPropVehicle timer handle casts."
}
$propVehicle = $propVehicle.Replace('#include "CPropVehicle.h"', '#include "CPropVehicle.h"' + [Environment]::NewLine + '#include <cstdint>')
$propVehicle = $propVehicle.Replace(
    'CBaseHandle myRef((unsigned long)pData);',
    'CBaseHandle myRef(static_cast<int>(static_cast<std::uint32_t>(reinterpret_cast<std::uintptr_t>(pData))));')
$propVehicle = $propVehicle.Replace(
    'timersys->CreateTimer(&sFixTimer, 1.0f, (void*) myRef, TIMER_FLAG_NO_MAPCHANGE);',
    'timersys->CreateTimer(&sFixTimer, 1.0f, reinterpret_cast<void *>(static_cast<std::intptr_t>(myRef.ToInt())), TIMER_FLAG_NO_MAPCHANGE);')
Set-Content -LiteralPath $PropVehicleFile -Value $propVehicle -Encoding utf8NoBOM

# Correct the upstream Windows vtable protection range. Its old length
# expression was offset * pointer_size, which becomes zero for slot 0 and
# modifies protection from the table start instead of the target slot.
$VTableHookFile = Join-Path $NpcRoot "CEntity\vtablehook.cpp"
$vtableHook = Get-Content -LiteralPath $VTableHookFile -Raw
$oldVTablePatch = @'
#ifdef _WIN32
	DWORD oldProtect;
	VirtualProtect(vtable, offset * sizeof(void*), PAGE_EXECUTE_READWRITE, &oldProtect);
#else
'@
$newVTablePatch = @'
#ifdef _WIN32
	void **slot = &vtable[offset];
	DWORD oldProtect = 0;
	if (!VirtualProtect(slot, sizeof(void *), PAGE_EXECUTE_READWRITE, &oldProtect))
		return old_method;
#else
'@
$oldVTableRestore = @'
#ifdef _WIN32
	DWORD dummy;
	VirtualProtect(vtable, offset * sizeof(void*), oldProtect, &dummy);
#else
'@
$newVTableRestore = @'
#ifdef _WIN32
	DWORD ignored = 0;
	VirtualProtect(slot, sizeof(void *), oldProtect, &ignored);
#else
'@
if (-not $vtableHook.Contains($oldVTablePatch) -or -not $vtableHook.Contains($oldVTableRestore)) {
    throw "Could not locate the legacy Windows vtable protection blocks."
}
$vtableHook = $vtableHook.Replace($oldVTablePatch, $newVTablePatch)
$vtableHook = $vtableHook.Replace($oldVTableRestore, $newVTableRestore)
Set-Content -LiteralPath $VTableHookFile -Value $vtableHook -Encoding utf8NoBOM

# MSVC's equivalent of GCC's diagnostic-only __PRETTY_FUNCTION__ token.
$AmmoCrateFile = Join-Path $NpcRoot "Custom\item_ammo_crate.cpp"
$ammoCrate = Get-Content -LiteralPath $AmmoCrateFile -Raw
if ($ammoCrate.Contains("__PRETTY_FUNCTION__")) {
    $ammoCrate = $ammoCrate.Replace("__PRETTY_FUNCTION__", "__FUNCSIG__")
    Set-Content -LiteralPath $AmmoCrateFile -Value $ammoCrate -Encoding utf8NoBOM
}

# C++20 made "concept" a reserved keyword. The 2011 NPC source uses this
# identifier in speech/behavior parameters and locals. Rename the token in
# the generated source copy so the C++23 SafetyHook dependency can compile.
$conceptFilesChanged = 0
foreach ($sourceFile in (Get-ChildItem -Path $NpcRoot -Recurse -File -Include *.cpp,*.h)) {
    $sourceText = [System.IO.File]::ReadAllText($sourceFile.FullName)
    if ([string]::IsNullOrEmpty($sourceText)) { continue }
    $updatedText = [regex]::Replace($sourceText, '\bconcept\b', 'conceptId')
    if ($updatedText -ne $sourceText) {
        Set-Content -LiteralPath $sourceFile.FullName -Value $updatedText -Encoding utf8NoBOM
        $conceptFilesChanged++
    }
}
if ($conceptFilesChanged -eq 0) {
    throw "Could not locate any legacy 'concept' identifiers in the upstream C++ sources."
}

# The x64 HL2SDK defines the pointer-sized task-failure type in ai_task.h.
# Both legacy headers independently redeclare it as int; remove both copies and
# include the SDK definition before CAI_Component first uses the type.
$AiComponentFile = Join-Path $NpcRoot "CEntity\AI\CAI_component.h"
$aiComponent = Get-Content -LiteralPath $AiComponentFile -Raw
$componentAlias = "typedef int AI_TaskFailureCode_t;"
if (-not $aiComponent.Contains($componentAlias)) {
    throw "Could not find the legacy task-failure typedef in CAI_component.h."
}
$aiComponent = $aiComponent.Replace($componentAlias, "// Use AI_TaskFailureCode_t from the x64 HL2SDK.")
$aiHullInclude = '#include <ai_hull.h>'
if (-not $aiComponent.Contains($aiHullInclude)) {
    throw "Could not find the ai_hull.h include in CAI_component.h."
}
if (-not $aiComponent.Contains('#include "ai_task.h"')) {
    $aiComponent = $aiComponent.Replace($aiHullInclude, $aiHullInclude + [Environment]::NewLine + '#include "ai_task.h"')
}
Set-Content -LiteralPath $AiComponentFile -Value $aiComponent -Encoding utf8NoBOM

$AiNavigatorFile = Join-Path $NpcRoot "CEntity\AI\CAI_Navigator.h"
$aiNavigator = Get-Content -LiteralPath $AiNavigatorFile -Raw
if (-not $aiNavigator.Contains($componentAlias)) {
    throw "Could not find the legacy task-failure typedef in CAI_Navigator.h."
}
$aiNavigator = $aiNavigator.Replace($componentAlias, "// Use AI_TaskFailureCode_t from CAI_component.h.")
Set-Content -LiteralPath $AiNavigatorFile -Value $aiNavigator -Encoding utf8NoBOM

# Replace the removed legacy SourceMod header name with its current equivalent.
$WeaponReplaceFile = Join-Path $NpcRoot "Custom\weapon_replace.cpp"
$weaponReplace = Get-Content -LiteralPath $WeaponReplaceFile -Raw
if (-not $weaponReplace.Contains('#include "sm_stringhashmap.h"')) {
    throw "Could not locate the legacy sm_stringhashmap.h include."
}
$weaponReplace = $weaponReplace.Replace('#include "sm_stringhashmap.h"', '#include "sm_hashmap.h"')
Set-Content -LiteralPath $WeaponReplaceFile -Value $weaponReplace -Encoding utf8NoBOM

# The x64 HL2SDK uses strong, pointer-sized string_t. The legacy framework
# assertion only applies to the 32-bit weak-string_t configuration.
$CutilSource = Join-Path $NpcRoot "CEntity\cutil.cpp"
$cutilText = Get-Content -LiteralPath $CutilSource -Raw
$oldStringAssert = "COMPILE_TIME_ASSERT( sizeof(string_t) == sizeof(int) );"
if (-not $cutilText.Contains($oldStringAssert)) {
    throw "Could not find the legacy string_t size assertion."
}
$cutilText = $cutilText.Replace($oldStringAssert, "// string_t is pointer-sized in the x64 SDK.")
Set-Content -LiteralPath $CutilSource -Value $cutilText -Encoding utf8NoBOM

# Match the current SDK's by-value IGameMovement API.
$GameMovementHeader = Join-Path $NpcRoot "CEntity\gamemovement.h"
$movementText = Get-Content -LiteralPath $GameMovementHeader -Raw
$tab = [char]9
foreach ($method in @("GetPlayerMins", "GetPlayerMaxs", "GetPlayerViewOffset")) {
    $old = "virtual Vector&" + $tab + $method
    $new = "virtual Vector" + $tab + $method
    if (-not $movementText.Contains($old)) {
        throw "Could not find legacy CGameMovement::$method declaration."
    }
    $movementText = $movementText.Replace($old, $new)
}
Set-Content -LiteralPath $GameMovementHeader -Value $movementText -Encoding utf8NoBOM

# A missing CEntity sound-emission origin must return a Vector, not integer NULL.
# Convert legacy fake handles explicitly when comparing or storing against typed handles.
$CombatCharacterSource = Join-Path $NpcRoot "CEntity\Class\CCombatCharacter.cpp"
$combatText = Get-Content -LiteralPath $CombatCharacterSource -Raw
$oldActiveWeaponCompare = "if ( pWeapon == m_hActiveWeapon )"
$newActiveWeaponCompare = "if ( pWeapon == m_hActiveWeapon.ptr->Get() )"
if (-not $combatText.Contains($oldActiveWeaponCompare)) {
    throw "Could not locate the fake-handle comparison in CCombatCharacter::Weapon_Detach."
}
$combatText = $combatText.Replace($oldActiveWeaponCompare, $newActiveWeaponCompare)
Set-Content -LiteralPath $CombatCharacterSource -Value $combatText -Encoding utf8NoBOM

$TriggerSource = Join-Path $NpcRoot "CEntity\Class\CTrigger.cpp"
$triggerText = Get-Content -LiteralPath $TriggerSource -Raw
$triggerPattern = 'CFakeHandle\s+hOther;\s*hOther\.Set\(\(pOther\)\?pOther->BaseEntity\(\):NULL\);\s*return\s*\(\s*m_hTouchingEntities->Find\(\s*hOther\s*\)\s*!=\s*m_hTouchingEntities->InvalidIndex\(\)\s*\);'
$triggerMatches = [regex]::Matches($triggerText, $triggerPattern)
if ($triggerMatches.Count -ne 1) {
    throw "Expected exactly one CFakeHandle lookup in CTrigger::IsTouching; found $($triggerMatches.Count)."
}
$newTriggerHandle = @'
    EHANDLE hOther;
    hOther.Set((pOther)?pOther->BaseEntity():NULL);
    return ( m_hTouchingEntities->Find( hOther ) != m_hTouchingEntities->InvalidIndex() );
'@
$triggerText = [regex]::Replace($triggerText, $triggerPattern, $newTriggerHandle)
Set-Content -LiteralPath $TriggerSource -Value $triggerText -Encoding utf8NoBOM

$EntitySource = Join-Path $NpcRoot "CEntity\CEntity.cpp"
$entityText = Get-Content -LiteralPath $EntitySource -Raw
$oldVectorNull = "RETURN_META_VALUE(MRES_IGNORED, NULL);"
if (-not $entityText.Contains($oldVectorNull)) {
    throw "Could not find the null Vector return in InternalGetSoundEmissionOrigin."
}
$entityText = $entityText.Replace($oldVectorNull, "RETURN_META_VALUE(MRES_IGNORED, vec3_origin);")
Set-Content -LiteralPath $EntitySource -Value $entityText -Encoding utf8NoBOM

# Fix the pointer-returning gamedata helper and make its relative-call decode x64-safe.
$SignFuncSource = Join-Path $NpcRoot "sign_func.cpp"
$signText = Get-Content -LiteralPath $SignFuncSource -Raw
$variableStart = $signText.IndexOf("static void* GetVariableViaGameConf")
$variableEnd = $signText.IndexOf("void HelperFunction::", $variableStart)
if ($variableStart -lt 0 -or $variableEnd -le $variableStart) {
    throw "Could not isolate GetVariableViaGameConf for the x64 return fix."
}
$variableBlock = $signText.Substring($variableStart, $variableEnd - $variableStart)
if (-not $variableBlock.Contains("return false;")) {
    throw "Could not find the invalid bool return in GetVariableViaGameConf."
}
$variableBlock = $variableBlock.Replace("return false;", "return nullptr;")
$signText = $signText.Substring(0, $variableStart) + $variableBlock + $signText.Substring($variableEnd)
$oldGameRulesAddress = "my_g_pGameRules = *reinterpret_cast<void ***>(addr + offset);"
$newGameRulesAddress = "my_g_pGameRules = *reinterpret_cast<void ***>(reinterpret_cast<unsigned char *>(addr) + offset);"
if (-not $signText.Contains($oldGameRulesAddress)) {
    throw "Could not find the legacy void-pointer arithmetic in FindGameRules."
}
$signText = $signText.Replace($oldGameRulesAddress, $newGameRulesAddress)

if (-not $signText.Contains("#include <cstdint>")) {
    $signText = "#include <cstdint>" + [Environment]::NewLine + $signText
}
Set-Content -LiteralPath $SignFuncSource -Value $signText -Encoding utf8NoBOM

# Keep the packed AI sight iterator token 32-bit. It is an opaque 4-byte
# scratch value, not an address; the old POINTER_HANDLE definition grows on x64.
$SensesHeader = Join-Path $NpcRoot "CEntity\AI\CAI_senses.h"
$sensesText = Get-Content -LiteralPath $SensesHeader -Raw
$oldSightHandle = "DECLARE_POINTER_HANDLE( AISightIter_t );"
if (-not $sensesText.Contains($oldSightHandle)) {
    throw "Could not locate AISightIter_t pointer-handle declaration."
}
$sensesText = $sensesText.Replace($oldSightHandle, "typedef int AISightIter_t;")
Set-Content -LiteralPath $SensesHeader -Value $sensesText -Encoding utf8NoBOM

# CAI_ResponseSystem uses CStringPool from the engine game-string pool header.
$ResponseSource = Join-Path $NpcRoot "CEntity\AI\CAI_ResponseSystem.cpp"
$responseText = Get-Content -LiteralPath $ResponseSource -Raw
if (-not $responseText.Contains('#include "tier1/stringpool.h"')) {
    $criteriaInclude = '#include "CAI_Criteria.h"'
    if (-not $responseText.Contains($criteriaInclude)) {
        throw "Could not find the CAI_Criteria include in CAI_ResponseSystem.cpp."
    }
    $responseText = $responseText.Replace($criteriaInclude, $criteriaInclude + [Environment]::NewLine + '#include "tier1/stringpool.h"')
}
Set-Content -LiteralPath $ResponseSource -Value $responseText -Encoding utf8NoBOM

# Scanner sound functions return string literals, so their declarations and
# definitions must be const-correct on MSVC.
$ScannerBaseHeader = Join-Path $NpcRoot "Monster\npc_basescanner.h"
$scannerBaseText = Get-Content -LiteralPath $ScannerBaseHeader -Raw
foreach ($method in @("GetScannerSoundPrefix", "GetEngineSound")) {
    $pattern = 'virtual\s+char\s*\*\s*' + $method
    $count = ([regex]::Matches($scannerBaseText, $pattern)).Count
    if ($count -ne 1) {
        throw "Expected one legacy char* $method declaration in npc_basescanner.h; found $count."
    }
    $scannerBaseText = [regex]::Replace($scannerBaseText, $pattern, "virtual const char *" + $method)
}
Set-Content -LiteralPath $ScannerBaseHeader -Value $scannerBaseText -Encoding utf8NoBOM

$ScannerHeader = Join-Path $NpcRoot "Monster\npc_scanner.h"
$scannerHeaderText = Get-Content -LiteralPath $ScannerHeader -Raw
foreach ($method in @("GetScannerSoundPrefix", "GetEngineSound")) {
    $pattern = 'char\s*\*\s*' + $method
    $count = ([regex]::Matches($scannerHeaderText, $pattern)).Count
    if ($count -ne 1) {
        throw "Expected one char* $method declaration in npc_scanner.h; found $count."
    }
    $scannerHeaderText = [regex]::Replace($scannerHeaderText, $pattern, "const char *" + $method)
}
Set-Content -LiteralPath $ScannerHeader -Value $scannerHeaderText -Encoding utf8NoBOM

$ScannerSource = Join-Path $NpcRoot "Monster\npc_scanner.cpp"
$scannerSourceText = Get-Content -LiteralPath $ScannerSource -Raw
foreach ($method in @("GetScannerSoundPrefix", "GetEngineSound")) {
    $pattern = 'char\s*\*\s*CNPC_CScanner::' + $method
    $count = ([regex]::Matches($scannerSourceText, $pattern)).Count
    if ($count -ne 1) {
        throw "Expected one char* CNPC_CScanner::$method definition; found $count."
    }
    $scannerSourceText = [regex]::Replace($scannerSourceText, $pattern, "const char *CNPC_CScanner::" + $method)
}
Set-Content -LiteralPath $ScannerSource -Value $scannerSourceText -Encoding utf8NoBOM

# Use the global C math declaration explicitly; MSVC does not expose
# std::atanf in this legacy source's include configuration.
$StalkerSource = Join-Path $NpcRoot "Monster\npc_stalker.cpp"
$stalkerText = Get-Content -LiteralPath $StalkerSource -Raw
if (-not $stalkerText.Contains("std::atanf(")) {
    throw "Could not find the legacy std::atanf call in npc_stalker.cpp."
}
$stalkerText = $stalkerText.Replace("std::atanf(", "::atanf(")
if (-not $stalkerText.Contains("#include <math.h>")) {
    $stalkerText = "#include <math.h>" + [Environment]::NewLine + $stalkerText
}
Set-Content -LiteralPath $StalkerSource -Value $stalkerText -Encoding utf8NoBOM

# The NPC-only build does not include CPropVehicle. Remove its optional
# vehicle-driver interaction paths, keeping ordinary melee/touch behavior.
$ZombieSource = Join-Path $NpcRoot "Monster\npc_basezombie.cpp"
$zombieText = Get-Content -LiteralPath $ZombieSource -Raw
$vehicleIncludePattern = '(?m)^[ \t]*#include\s+"CPropVehicle\.h"[ \t]*\r?\n'
$zombieText = [regex]::Replace($zombieText, $vehicleIncludePattern, '')
$zombiePattern = 'CEntity \*CEnemy = GetEnemy\(\);.*?\r?\n\t\t\}'
$zombieMatches = [regex]::Matches($zombieText, $zombiePattern, [System.Text.RegularExpressions.RegexOptions]::Singleline)
if ($zombieMatches.Count -ne 1) {
    throw "Expected exactly one zombie vehicle-driver branch; found $($zombieMatches.Count)."
}
$zombieText = [regex]::Replace(
    $zombieText,
    $zombiePattern,
    "// Vehicle-driver damage forwarding is omitted from this NPC-only build.",
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
if ($zombieText.Contains("CE_CPropVehicleDriveable")) {
    throw "A CE_CPropVehicleDriveable reference remains in npc_basezombie.cpp after pruning."
}

# Remove the now-unused driver bookkeeping and the post-hit driver damage check.
$driverDeclarations = '(?m)^[ \t]*int iDriverInitialHealth = -1;\r?\n[ \t]*CEntity \*pDriver = NULL;\r?\n'
if (([regex]::Matches($zombieText, $driverDeclarations)).Count -ne 1) {
    throw "Could not isolate the optional zombie vehicle-driver local variables."
}
$zombieText = [regex]::Replace($zombieText, $driverDeclarations, '')
$driverDamageCheck = '(?s)\tif \( pDriver && iDriverInitialHealth != pDriver->GetHealth\(\) \)\s*\{\s*pHurt = pDriver;\s*\}'
if (([regex]::Matches($zombieText, $driverDamageCheck)).Count -ne 1) {
    throw "Could not isolate the optional zombie vehicle-driver damage check."
}
$zombieText = [regex]::Replace($zombieText, $driverDamageCheck, "// Vehicle-driver damage forwarding is omitted from this NPC-only build.")
Set-Content -LiteralPath $ZombieSource -Value $zombieText -Encoding utf8NoBOM

$AntlionSource = Join-Path $NpcRoot "Monster\npc_antlion.cpp"
$antlionText = Get-Content -LiteralPath $AntlionSource -Raw
$antlionText = [regex]::Replace($antlionText, $vehicleIncludePattern, '')
$antlionStart = $antlionText.IndexOf("if ( pPlayer && pPlayer->IsInAVehicle() )")
$antlionEnd = $antlionText.IndexOf("BaseClass::Touch( pOther );", $antlionStart)
if ($antlionStart -lt 0 -or $antlionEnd -le $antlionStart) {
    throw "Could not isolate the antlion vehicle-collision behavior."
}
$antlionEndLineStart = $antlionText.LastIndexOf([Environment]::NewLine, $antlionEnd)
if ($antlionEndLineStart -lt 0) {
    throw "Could not find the BaseClass::Touch line start in npc_antlion.cpp."
}
$antlionEndLineStart += [Environment]::NewLine.Length
$antlionText = $antlionText.Substring(0, $antlionStart) +
    "// Vehicle collision handling is omitted from this NPC-only build." +
    [Environment]::NewLine + [Environment]::NewLine +
    $antlionText.Substring($antlionEndLineStart)
Set-Content -LiteralPath $AntlionSource -Value $antlionText -Encoding utf8NoBOM

# The 2026 CSS SDK made several CStudioHdr accessors non-const. The NPC
# framework owns equivalent implementations; keep their legacy const API
# without changing object layout or the virtual table.
$StudioHeaderPath = Join-Path $Hl2SdkRoot "public\studio.h"
$studioHeader = Get-Content -LiteralPath $StudioHeaderPath -Raw
$studioClassMatch = [regex]::Match($studioHeader, 'class\s+CStudioHdr\s*\{')
if (-not $studioClassMatch.Success) {
    throw "Could not locate the CStudioHdr class in studio.h."
}
$studioClassStart = $studioClassMatch.Index
$studioClassTail = $studioHeader.Substring($studioClassStart)
$classEndMatch = [regex]::Match($studioClassTail, '(?m)^\};\s*$')
if (-not $classEndMatch.Success) {
    throw "Could not locate the end of CStudioHdr in studio.h."
}
$studioClassLength = $classEndMatch.Index + $classEndMatch.Length
$studioClassText = $studioClassTail.Substring(0, $studioClassLength)
$studioHeaderPrefix = $studioHeader.Substring(0, $studioClassStart)
$studioHeaderSuffix = $studioClassTail.Substring($studioClassLength)

$studioHeaderPatches = @(
    @{ Pattern = 'mstudioanimdesc_t\s*&pAnimdesc\(\s*int i\s*\);'; Replacement = 'mstudioanimdesc_t &pAnimdesc( int i ) const;' },
    @{ Pattern = 'mstudioseqdesc_t\s*&pSeqdesc\(\s*int iSequence\s*\);'; Replacement = 'mstudioseqdesc_t &pSeqdesc( int iSequence ) const;' },
    @{ Pattern = 'const mstudioattachment_t\s*&pAttachment\(\s*int i\s*\);'; Replacement = 'const mstudioattachment_t &pAttachment( int i ) const;' },
    @{ Pattern = 'int\s+GetAttachmentBone\(\s*int i\s*\);'; Replacement = 'int GetAttachmentBone( int i ) const;' },
    @{ Pattern = 'int\s+EntryNode\(\s*int iSequence\s*\);'; Replacement = 'int EntryNode( int iSequence ) const;' },
    @{ Pattern = 'int\s+ExitNode\(\s*int iSequence\s*\);'; Replacement = 'int ExitNode( int iSequence ) const;' },
    @{ Pattern = 'char\s*\*pszNodeName\(\s*int iNode\s*\);'; Replacement = 'const char *pszNodeName( int iNode ) const;' },
    @{ Pattern = 'const studiohdr_t\s*\*GroupStudioHdr\(\s*int group\s*\);'; Replacement = 'const studiohdr_t *GroupStudioHdr( int group ) const;' },
    @{ Pattern = 'const mstudioposeparamdesc_t\s*&pPoseParameter\(\s*int i\s*\);'; Replacement = 'const mstudioposeparamdesc_t &pPoseParameter( int i ) const;' }
)
foreach ($patch in $studioHeaderPatches) {
    $matches = [regex]::Matches($studioClassText, $patch.Pattern)
    if ($matches.Count -ne 1) {
        throw "Expected exactly one CStudioHdr declaration for pattern $($patch.Pattern); found $($matches.Count)."
    }
    $studioClassText = [regex]::Replace($studioClassText, $patch.Pattern, $patch.Replacement)
}
$studioHeader = $studioHeaderPrefix + $studioClassText + $studioHeaderSuffix
Set-Content -LiteralPath $StudioHeaderPath -Value $studioHeader -Encoding utf8NoBOM

# Sanity check: no IA-32 detour engine or Linux-only build flags should remain.
if ($cmake -match 'asm/asm\.c|(?m)^\s*CDetour/detours\.cpp|\-m32|\-msse|\-Wl,|error\(fixme\)') {
    throw "Legacy 32-bit/Linux compiler or detour configuration remains in patched CMakeLists.txt."
}
if ($cmake -notmatch 'public/CDetour/detours\.cpp') {
    throw "CMake did not switch to SourceMod's x64-safe CDetour implementation."
}

Write-Host "Configuring Monster native port for Windows x64..." -ForegroundColor Cyan
cmake -S $NpcRoot -B $BuildRoot -G "Visual Studio 17 2022" -A x64
if ($LASTEXITCODE -ne 0) { throw "CMake configuration failed (exit $LASTEXITCODE)." }

Write-Host "Compiling Monster native extension..." -ForegroundColor Cyan
cmake --build $BuildRoot --config Release --parallel
if ($LASTEXITCODE -ne 0) { throw "Native extension compilation failed (exit $LASTEXITCODE)." }

$Dll = Join-Path $BuildRoot "package\addons\sourcemod\extensions\x64\monster.ext.dll"
if (-not (Test-Path $Dll)) {
    throw "Expected x64 DLL not found: $Dll"
}
Write-Host "SUCCESS: $Dll" -ForegroundColor Green
Write-Host "IMPORTANT: this experimental build refuses runtime startup until x64 gamedata is validated." -ForegroundColor Yellow
