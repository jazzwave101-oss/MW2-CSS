[CmdletBinding()]
param([string]$SourceModCommit = 'b41188c7c')

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Deps = Join-Path $Root 'deps'
$SM = Join-Path $Deps 'sourcemod'
$Build = Join-Path $Root 'build'

foreach ($cmd in @('git','cmake')) {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "Required command missing: $cmd" }
}
if (-not (Test-Path $SM)) {
    New-Item -ItemType Directory -Force -Path $Deps | Out-Null
    & git clone https://github.com/alliedmodders/sourcemod.git $SM
    if ($LASTEXITCODE -ne 0) { throw 'SourceMod clone failed.' }
}
& git -C $SM fetch origin
if ($LASTEXITCODE -ne 0) { throw 'SourceMod fetch failed.' }
& git -C $SM checkout --detach $SourceModCommit
if ($LASTEXITCODE -ne 0) { throw "Could not checkout SourceMod $SourceModCommit." }
& git -C $SM submodule update --init --recursive
if ($LASTEXITCODE -ne 0) { throw 'SourceMod submodule initialization failed.' }

& cmake -S $Root -B $Build -G "Visual Studio 17 2022" -A x64 "-DSOURCEMOD_ROOT=$SM"
if ($LASTEXITCODE -ne 0) { throw 'CMake configuration failed.' }
& cmake --build $Build --config Release --parallel
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed; inspect the complete build log.' }
$Dll = Join-Path $Build 'package\addons\sourcemod\extensions\x64\monster.ext.dll'
if (-not (Test-Path $Dll)) { throw "Expected DLL not found: $Dll" }
Write-Host "SUCCESS: $Dll" -ForegroundColor Green
