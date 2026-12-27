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
$singlePrecisionLibrary = Join-Path $media 'mathieeesingbas-3.2-a500.library'
$smokeSource = Join-Path $repositoryRoot 'scripts\amigaos-smoke\libm3\src'
$invokeSmoke = Join-Path $PSScriptRoot 'invoke-smoke.ps1'

$profiles = @(
    @{
        Name = 'Workbench 1.3'
        WorkbenchAdf = (Join-Path $media 'wb13-df0-two-drive-20261220.adf')
        KickstartRom = (Join-Path $media 'ks13.rom')
        KickstartVersion = '34.5'
        Template = (Join-Path $PSScriptRoot 'wb13.uae.in')
    },
    @{
        Name = 'Workbench 2.04'
        WorkbenchAdf = (Join-Path $media 'wb204.adf')
        KickstartRom = (Join-Path $media 'ks204.rom')
        KickstartVersion = '37.175'
        Template = (Join-Path $PSScriptRoot 'wb204.uae.in')
    },
    @{
        Name = 'Workbench 3.1'
        WorkbenchAdf = (Join-Path $media 'wb31.adf')
        KickstartRom = (Join-Path $media 'ks31-verified.rom')
        KickstartVersion = '40.63'
        Template = (Join-Path $PSScriptRoot 'wb31.uae.in')
    },
    @{
        Name = 'AmigaOS 3.2 Install disk'
        WorkbenchAdf = (Join-Path $media 'install32.adf')
        KickstartRom = (Join-Path $media 'ks32.rom')
        KickstartVersion = '47.96'
        Template = (Join-Path $PSScriptRoot 'wb31.uae.in')
    }
)

$requiredFiles = @(
    $cm3,
    $config,
    $xdfTool,
    $stripTool,
    $singlePrecisionLibrary,
    (Join-Path $media 'wb32.adf'),
    $invokeSmoke,
    (Join-Path $smokeSource 'Main.m3'),
    (Join-Path $smokeSource 'm3makefile'),
    (Join-Path $cm3Prefix 'pkg\libm3\M68K_AMIGAOS\libm3.a'),
    (Join-Path $cm3Prefix 'pkg\m3core\M68K_AMIGAOS\libm3core.a')
)
foreach ($profile in $profiles) {
    $requiredFiles += $profile.WorkbenchAdf
    $requiredFiles += $profile.KickstartRom
    $requiredFiles += $profile.Template
}
foreach ($required in $requiredFiles) {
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
$programBinary = Join-Path $sessionRoot 'build\M68K_AMIGAOS\amiga-libm3-file-smoke'
New-Item -ItemType Directory -Path $buildSource -Force | Out-Null

# Kickstart 1.3 needs this library on disk for the linked file program.
$wb13BootDisk = Join-Path $sessionRoot 'wb13-with-single-precision.adf'
Copy-Item -LiteralPath $profiles[0].WorkbenchAdf -Destination $wb13BootDisk
& $xdfTool $wb13BootDisk write $singlePrecisionLibrary 'Libs/mathieeesingbas.library'
if ($LASTEXITCODE -ne 0) {
    throw 'Could not add the single precision library to the 1.3 boot disk copy'
}
$profiles[0].WorkbenchAdf = $wb13BootDisk

# The current binary needs more memory than the original 1.3 smoke profile.
$wb13ProfileTemplate = Join-Path $sessionRoot 'wb13-4mb.uae.in'
$wb13Profile = [System.IO.File]::ReadAllText($profiles[0].Template)
if (-not $wb13Profile.Contains('fastmem_size=0')) {
    throw 'The Workbench 1.3 profile no longer has the expected Fast RAM setting'
}
$wb13Profile = $wb13Profile.Replace('fastmem_size=0', 'fastmem_size=4')
[System.IO.File]::WriteAllText($wb13ProfileTemplate, $wb13Profile)
$profiles[0].Template = $wb13ProfileTemplate

# The 3.2 Install disk omits double math libraries that are on its Workbench disk.
# This private boot copy does not represent a full installed 3.2 system.
$ks32MathFiles = @('mathieeedoubbas.library', 'mathieeedoubtrans.library')
Push-Location $sessionRoot
try {
    foreach ($name in $ks32MathFiles) {
        & $xdfTool (Join-Path $media 'wb32.adf') read "Libs/$name"
        if ($LASTEXITCODE -ne 0) {
            throw "Could not extract the 3.2 math library: $name"
        }
    }
}
finally {
    Pop-Location
}

$ks32BootDisk = Join-Path $sessionRoot 'install32-with-math.adf'
Copy-Item -LiteralPath $profiles[3].WorkbenchAdf -Destination $ks32BootDisk
& $xdfTool $ks32BootDisk `
    delete 'Libs/workbench.library' `
    '+' write (Join-Path $sessionRoot $ks32MathFiles[0]) "Libs/$($ks32MathFiles[0])" `
    '+' write (Join-Path $sessionRoot $ks32MathFiles[1]) "Libs/$($ks32MathFiles[1])"
if ($LASTEXITCODE -ne 0) {
    throw 'Could not prepare the 3.2 Install disk copy'
}
$profiles[3].WorkbenchAdf = $ks32BootDisk

$ks32ProfileTemplate = Join-Path $sessionRoot 'ks32-install-8mb.uae.in'
$ks32Profile = [System.IO.File]::ReadAllText($profiles[3].Template)
if (-not $ks32Profile.Contains('fastmem_size=4')) {
    throw 'The source profile no longer has the expected Fast RAM setting'
}
$ks32Profile = $ks32Profile.Replace(
    'config_description=CM3 headless Workbench 3.1 smoke',
    'config_description=CM3 headless AmigaOS 3.2 Install disk smoke'
).Replace('fastmem_size=4', 'fastmem_size=8')
[System.IO.File]::WriteAllText($ks32ProfileTemplate, $ks32Profile)
$profiles[3].Template = $ks32ProfileTemplate

$mediaManifest = [ordered]@{
    Workbench13SourceSHA256 = (Get-FileHash -LiteralPath (Join-Path $media 'wb13-df0-two-drive-20261220.adf') -Algorithm SHA256).Hash
    SinglePrecisionLibrarySHA256 = (Get-FileHash -LiteralPath $singlePrecisionLibrary -Algorithm SHA256).Hash
    Workbench13PreparedSHA256 = (Get-FileHash -LiteralPath $wb13BootDisk -Algorithm SHA256).Hash
    Install32SourceSHA256 = (Get-FileHash -LiteralPath (Join-Path $media 'install32.adf') -Algorithm SHA256).Hash
    Workbench32SourceSHA256 = (Get-FileHash -LiteralPath (Join-Path $media 'wb32.adf') -Algorithm SHA256).Hash
    DoubleBasicLibrarySHA256 = (Get-FileHash -LiteralPath (Join-Path $sessionRoot $ks32MathFiles[0]) -Algorithm SHA256).Hash
    DoubleTranscendentalLibrarySHA256 = (Get-FileHash -LiteralPath (Join-Path $sessionRoot $ks32MathFiles[1]) -Algorithm SHA256).Hash
    Install32PreparedSHA256 = (Get-FileHash -LiteralPath $ks32BootDisk -Algorithm SHA256).Hash
}
$mediaManifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $sessionRoot 'media-manifest.json')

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
            throw 'CM3 failed to build the libm3 file smoke program'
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

$common = @{
    XdfTool = $xdfTool
    StripTool = $stripTool
    ProgramBinary = $programBinary
    ProgramName = 'CM3File'
    RunRoot = (Join-Path $sessionRoot 'runs')
    WinUAESourceLinux = $WinUAESourceLinux
    WinUAEBuildLinux = $WinUAEBuildLinux
    ExpectedResult = 'PASS libm3 file'
    GuestArguments = 'cm3-alpha "two words" @M3cm3probe=ok @M3headless=1'
    WritableProgramDisk = $true
    TimeoutSeconds = 180
}

Write-Output "Headless libm3 file matrix session: $sessionRoot"
foreach ($profile in $profiles) {
    Write-Output "Testing $($profile.Name)"
    & $invokeSmoke @common `
        -WorkbenchAdf $profile.WorkbenchAdf `
        -KickstartRom $profile.KickstartRom `
        -ExpectedKickstartVersion $profile.KickstartVersion `
        -ProfileTemplate $profile.Template
}

Write-Output "Headless libm3 file matrix passed: $sessionRoot"
