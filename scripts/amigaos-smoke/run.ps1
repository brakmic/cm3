param(
    [Parameter(Mandatory = $true)]
    [string]$Cm3Prefix,

    [Parameter(Mandatory = $true)]
    [string]$AmigaGccBin,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$fixtureDirectory = Join-Path $PSScriptRoot 'src'
$sourceDirectory = Join-Path ([System.IO.Path]::GetFullPath($OutputDirectory)) 'src'
$buildDirectory = Join-Path (Split-Path $sourceDirectory -Parent) 'M68K_AMIGAOS'
$cm3 = Join-Path $Cm3Prefix 'bin\cm3.exe'
$gcc = Join-Path $AmigaGccBin 'm68k-amigaos-g++.exe'
$linker = Join-Path $AmigaGccBin 'm68k-amigaos-ld.exe'
$nm = Join-Path $AmigaGccBin 'm68k-amigaos-nm.exe'
$objdump = Join-Path $AmigaGccBin 'm68k-amigaos-objdump.exe'
$config = Join-Path $repositoryRoot 'm3-sys\cminstall\src\config\M68K_AMIGAOS'
$runtimeInterface = Join-Path $repositoryRoot 'm3-libs\m3core\src\runtime\common\RTHooks.i3'
$coreSource = Join-Path $repositoryRoot 'm3-libs\m3core\src'
$memoryAdapter = Join-Path $coreSource 'runtime\AMIGAOS\RTOSc.c'
$memoryProbe = Join-Path $PSScriptRoot 'memory_probe.cpp'
$stackAdapter = Join-Path $coreSource 'runtime\AMIGAOS\RTThreadC.c'
$stackProbe = Join-Path $PSScriptRoot 'stack_probe.cpp'
$environmentAdapter = Join-Path $coreSource 'runtime\common\RTLinkerC.c'
$environmentProbe = Join-Path $PSScriptRoot 'environment_probe.cpp'

foreach ($required in @($cm3, $gcc, $linker, $nm, $objdump, $config, $runtimeInterface, $memoryAdapter, $memoryProbe, $stackAdapter, $stackProbe, $environmentAdapter, $environmentProbe)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

New-Item -ItemType Directory -Path $sourceDirectory -Force | Out-Null
foreach ($name in @('AbiSmoke.i3', 'AbiSmoke.m3', 'AbiExternal.i3', 'AbiExternalC.c', 'm3makefile')) {
    Copy-Item -LiteralPath (Join-Path $fixtureDirectory $name) -Destination (Join-Path $sourceDirectory $name) -Force
}
Copy-Item -LiteralPath $runtimeInterface -Destination (Join-Path $sourceDirectory 'RTHooks.i3') -Force

$originalInstall = $env:CM3_INSTALL
$originalConfig = $env:M3CONFIG
$originalPath = $env:PATH

try {
    $env:CM3_INSTALL = [System.IO.Path]::GetFullPath($Cm3Prefix)
    $env:M3CONFIG = $config
    $env:PATH = "$AmigaGccBin;$originalPath"

    Push-Location $sourceDirectory
    try {
        & $cm3 -build -keep -DTARGET=M68K_AMIGAOS
        if ($LASTEXITCODE -ne 0) {
            throw 'CM3 failed to build the Amiga ABI smoke library'
        }
    }
    finally {
        Pop-Location
    }

    $generatedFile = Join-Path $buildDirectory 'AbiSmoke.m3.cpp'
    $objectFile = Join-Path $buildDirectory 'AbiSmoke.m3.o'
    $externalObject = Join-Path $buildDirectory 'AbiExternalC.o'
    $archiveFile = Join-Path $buildDirectory 'libabi-smoke.a'
    foreach ($result in @($generatedFile, $objectFile, $externalObject, $archiveFile)) {
        if (-not (Test-Path -LiteralPath $result -PathType Leaf)) {
            throw "Expected build result is missing: $result"
        }
    }

    $generatedSource = Get-Content -LiteralPath $generatedFile -Raw
    $record = [regex]::Match(
        $generatedSource,
        '(?s)struct (T[0-9A-F]+)\{\s*UCHAR tag;\s*INTEGER value;\s*INT64 wide;\s*ADDRESS pointer;'
    )
    if (-not $record.Success) {
        throw 'Generated C++ does not contain the expected Modula-3 record'
    }

    $packedRecord = [regex]::Match(
        $generatedSource,
        '(?s)struct (T[0-9A-F]+)\{\s*UINT8 first:3;\s*UINT8 second:5;.*?INTEGER value;'
    )
    if (-not $packedRecord.Success) {
        throw 'Generated C++ does not contain the expected packed record'
    }

    $recordName = $record.Groups[1].Value
    $packedName = $packedRecord.Groups[1].Value
    $layoutSource = @"
#include <stddef.h>
#include "AbiSmoke.m3.cpp"

static_assert(sizeof($recordName) == 18, "record size");
static_assert(offsetof($recordName, tag) == 0, "tag offset");
static_assert(offsetof($recordName, value) == 2, "integer offset");
static_assert(offsetof($recordName, wide) == 6, "longint offset");
static_assert(offsetof($recordName, pointer) == 14, "pointer offset");
static_assert(sizeof($packedName) == 6, "packed record size");
static_assert(offsetof($packedName, value) == 2, "packed integer offset");
"@
    $layoutFile = Join-Path $buildDirectory 'layout_check.cpp'
    $layoutObject = Join-Path $buildDirectory 'layout_check.o'
    Set-Content -LiteralPath $layoutFile -Value $layoutSource -Encoding ascii
    & $gcc -m68000 -msoft-float -mcrt=nix13 -std=c++11 -c $layoutFile -o $layoutObject
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC disagrees with the CM3 record layout'
    }

    $objectDescription = & $objdump -f $objectFile
    $descriptionText = $objectDescription -join "`n"
    if ($LASTEXITCODE -ne 0 -or $descriptionText -notmatch 'architecture: m68k:68000') {
        throw 'The CM3 object is not a 68000 Amiga object'
    }

    $linkedObject = Join-Path $buildDirectory 'abi-ffi-linked.o'
    & $linker -r -o $linkedObject $objectFile $externalObject
    if ($LASTEXITCODE -ne 0) {
        throw 'The generated Modula-3 call did not link with the C function'
    }

    $linkedSymbols = (& $nm -g $linkedObject) -join "`n"
    if ($LASTEXITCODE -ne 0 -or $linkedSymbols -notmatch '(?m)^[0-9a-fA-F]+\s+T _amiga_abi_echo$') {
        throw 'The linked object does not contain the expected C binding'
    }

    $memoryObject = Join-Path $buildDirectory 'RTOSc-amiga.o'
    $memoryExecutable = Join-Path $buildDirectory 'amiga-memory-probe'
    & $gcc -m68000 -msoft-float -mcrt=nix13 -I $coreSource -c $memoryAdapter -o $memoryObject
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC failed to compile the Exec memory adapter'
    }

    & $gcc -m68000 -msoft-float -mcrt=nix13 $memoryProbe $memoryObject -o $memoryExecutable
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC failed to link the Exec memory probe'
    }

    $stackObject = Join-Path $buildDirectory 'RTThreadC-amiga.o'
    $stackExecutable = Join-Path $buildDirectory 'amiga-stack-probe'
    & $gcc -m68000 -msoft-float -mcrt=nix13 -I $coreSource -c $stackAdapter -o $stackObject
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC failed to compile the task stack adapter'
    }

    & $gcc -m68000 -msoft-float -mcrt=nix13 $stackProbe $stackObject -o $stackExecutable
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC failed to link the task stack probe'
    }

    $environmentObject = Join-Path $buildDirectory 'RTLinkerC-amiga.o'
    $environmentExecutable = Join-Path $buildDirectory 'amiga-environment-probe'
    & $gcc -m68000 -msoft-float -mcrt=nix13 -I $coreSource -c $environmentAdapter -o $environmentObject
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC failed to compile the environment adapter'
    }

    & $gcc -m68000 -msoft-float -mcrt=nix13 $environmentProbe $environmentObject -o $environmentExecutable
    if ($LASTEXITCODE -ne 0) {
        throw 'Amiga GCC failed to link the environment probe'
    }

    Write-Output "Amiga ABI smoke passed: $archiveFile"
    Write-Output "Amiga Exec memory probe built: $memoryExecutable"
    Write-Output "Amiga task stack probe built: $stackExecutable"
    Write-Output "Amiga environment probe built: $environmentExecutable"
}
finally {
    $env:CM3_INSTALL = $originalInstall
    $env:M3CONFIG = $originalConfig
    $env:PATH = $originalPath
}
