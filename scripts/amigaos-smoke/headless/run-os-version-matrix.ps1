param(
    [Parameter(Mandatory = $true)]
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$Cm3Prefix,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [string]$RunRoot
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $PSScriptRoot '..\..\..')
)
$toolchainRoot = [System.IO.Path]::GetFullPath($ToolchainRoot)
$cm3Prefix = [System.IO.Path]::GetFullPath($Cm3Prefix)
$media = Join-Path $toolchainRoot 'emulator\test-media'
$cm3 = Join-Path $cm3Prefix 'bin\cm3.exe'
$config = Join-Path $repositoryRoot 'm3-sys\cminstall\src\config\M68K_AMIGAOS'
$gccBin = Join-Path $toolchainRoot 'windows\amiga-gcc\bin'
$xdfTool = Join-Path $toolchainRoot 'windows\amitools-venv\Scripts\xdftool.exe'
$stripTool = Join-Path $gccBin 'm68k-amigaos-strip.exe'
$smokeSource = Join-Path $repositoryRoot 'scripts\amigaos-smoke\os-version\src'

foreach ($required in @(
    $cm3,
    $config,
    $xdfTool,
    $stripTool,
    (Join-Path $smokeSource 'Main.m3'),
    (Join-Path $smokeSource 'm3makefile'),
    (Join-Path $cm3Prefix 'pkg\amigaos\M68K_AMIGAOS\libamigaos.a'),
    (Join-Path $cm3Prefix 'pkg\libm3\M68K_AMIGAOS\libm3.a'),
    (Join-Path $cm3Prefix 'pkg\m3core\M68K_AMIGAOS\libm3core.a'),
    (Join-Path $media 'wb13-df0-two-drive-20261220.adf'),
    (Join-Path $media 'ks13.rom'),
    (Join-Path $media 'wb204.adf'),
    (Join-Path $media 'ks204.rom')
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

if (-not $RunRoot) {
    $RunRoot = Join-Path $media 'headless-runs'
}
$sessionId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
$sessionRoot = Join-Path ([System.IO.Path]::GetFullPath($RunRoot)) $sessionId
$buildSource = Join-Path $sessionRoot 'build\src'
$programBinary = Join-Path $sessionRoot 'build\M68K_AMIGAOS\CM3OSVersion'
New-Item -ItemType Directory -Path $buildSource -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $smokeSource 'Main.m3') -Destination $buildSource
Copy-Item -LiteralPath (Join-Path $smokeSource 'm3makefile') -Destination $buildSource

$originalInstall = $env:CM3_INSTALL
$originalConfig = $env:M3CONFIG
$originalPath = $env:PATH
try {
    $env:CM3_INSTALL = $cm3Prefix
    $env:M3CONFIG = $config
    $env:PATH = "$gccBin;$originalPath"

    Push-Location $buildSource
    try {
        & $cm3 -build -keep -DTARGET=M68K_AMIGAOS
        if ($LASTEXITCODE -ne 0) {
            throw 'CM3 failed to build the OS version smoke program'
        }
    }
    finally {
        Pop-Location
    }
}
finally {
    $env:CM3_INSTALL = $originalInstall
    $env:M3CONFIG = $originalConfig
    $env:PATH = $originalPath
}

if (-not (Test-Path -LiteralPath $programBinary -PathType Leaf)) {
    throw "CM3 did not produce the expected program: $programBinary"
}

$invokeSmoke = Join-Path $PSScriptRoot 'invoke-smoke.ps1'
$runs = Join-Path $sessionRoot 'runs'
$common = @{
    XdfTool = $xdfTool
    StripTool = $stripTool
    ProgramBinary = $programBinary
    ProgramName = 'CM3OSVersion'
    RunRoot = $runs
    WinUAESourceLinux = $WinUAESourceLinux
    WinUAEBuildLinux = $WinUAEBuildLinux
}

Write-Output "Headless matrix session: $sessionRoot"
& $invokeSmoke @common `
    -WorkbenchAdf (Join-Path $media 'wb13-df0-two-drive-20261220.adf') `
    -KickstartRom (Join-Path $media 'ks13.rom') `
    -ExpectedResult 'PASS 34.2' `
    -ExpectedKickstartVersion '34.5' `
    -ProfileTemplate (Join-Path $PSScriptRoot 'wb13.uae.in')

& $invokeSmoke @common `
    -WorkbenchAdf (Join-Path $media 'wb204.adf') `
    -KickstartRom (Join-Path $media 'ks204.rom') `
    -ExpectedResult 'PASS 37.132' `
    -ExpectedKickstartVersion '37.175' `
    -ProfileTemplate (Join-Path $PSScriptRoot 'wb204.uae.in')

Write-Output "Headless OS version matrix passed: $sessionRoot"
