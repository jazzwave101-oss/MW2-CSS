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

$CMakeFile = Join-Path $NpcRoot "CMakeLists.txt"
$cmake = Get-Content -LiteralPath $CMakeFile -Raw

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

# The 64-bit HL2SDK already defines AI_TaskFailureCode_t as intp (pointer-sized).
# Upstream hard-codes it to int, which conflicts with the SDK and would also
# truncate MakeFailCode(string) pointer payloads on Win64.
$AiComponentFile = Join-Path $NpcRoot "CEntity\\AI\\CAI_component.h"
$aiComponent = Get-Content -LiteralPath $AiComponentFile -Raw
$legacyTaskFailureAlias = "typedef int AI_TaskFailureCode_t;"
if (-not $aiComponent.Contains($legacyTaskFailureAlias)) {
    throw "Could not locate the upstream 32-bit AI_TaskFailureCode_t alias."
}
$aiComponent = $aiComponent.Replace(
    $legacyTaskFailureAlias,
    "// Use AI_TaskFailureCode_t from the HL2SDK (intp on x64).")
Set-Content -LiteralPath $AiComponentFile -Value $aiComponent -Encoding utf8NoBOM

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
