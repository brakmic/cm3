param(
    [Parameter(Mandatory = $true)]
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$Cm3Prefix,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [string]$RunRoot,

    [Parameter(Mandatory = $true)]
    [string]$InstalledSystemDirectory,

    [Parameter(Mandatory = $true)]
    [string]$KickstartRom,

    [string]$ExpectedInstalledRelease = 'Release 3.2',

    [string]$ExpectedKickstartVersion = '47.96',

    [string]$ExpectedExecVersion = '47.7'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
$toolchainRoot = [System.IO.Path]::GetFullPath($ToolchainRoot)
$cm3Prefix = [System.IO.Path]::GetFullPath($Cm3Prefix)
$cm3 = Join-Path $cm3Prefix 'bin\cm3.exe'
$config = Join-Path $repositoryRoot 'm3-sys\cminstall\src\config\M68K_AMIGAOS'
$gccBin = Join-Path $toolchainRoot 'windows\amiga-gcc\bin'
$xdfTool = Join-Path $toolchainRoot 'windows\amitools-venv\Scripts\xdftool.exe'
$stripTool = Join-Path $gccBin 'm68k-amigaos-strip.exe'
$invokeInstalled = Join-Path $PSScriptRoot 'invoke-installed.ps1'

foreach ($required in @(
    $cm3,
    $config,
    $KickstartRom,
    $xdfTool,
    $stripTool,
    $invokeInstalled,
    (Join-Path $cm3Prefix 'pkg\amigaos\M68K_AMIGAOS\libamigaos.a'),
    (Join-Path $cm3Prefix 'pkg\libm3\M68K_AMIGAOS\libm3.a'),
    (Join-Path $cm3Prefix 'pkg\m3core\M68K_AMIGAOS\libm3core.a')
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}
if (-not (Test-Path -LiteralPath $InstalledSystemDirectory -PathType Container)) {
    throw "The installed Workbench drive is missing: $InstalledSystemDirectory"
}
if (-not $RunRoot) {
    $RunRoot = Join-Path ([System.IO.Path]::GetTempPath()) 'cm3-amiga-runs\installed-wb32-build'
}

$sessionId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
$sessionRoot = Join-Path ([System.IO.Path]::GetFullPath($RunRoot)) $sessionId
$cases = @(
    @{
        Name = 'OS version'
        Source = (Join-Path $repositoryRoot 'scripts\amigaos-smoke\os-version\src')
        BinaryName = 'CM3OSVersion'
        ProgramName = 'CM3OSVersion'
        GuestArguments = 'HEADLESS-RESULT'
        ExpectedResult = "PASS $ExpectedExecVersion"
    },
    @{
        Name = 'libm3 file operations'
        Source = (Join-Path $repositoryRoot 'scripts\amigaos-smoke\libm3\src')
        BinaryName = 'amiga-libm3-file-smoke'
        ProgramName = 'CM3File'
        GuestArguments = 'cm3-alpha "two words" @M3cm3probe=ok @M3headless=1'
        ExpectedResult = 'PASS libm3 file'
    }
)

$originalInstall = $env:CM3_INSTALL
$originalConfig = $env:M3CONFIG
$originalPath = $env:PATH
try {
    $env:CM3_INSTALL = $cm3Prefix
    $env:M3CONFIG = $config
    $env:PATH = "$gccBin;$originalPath"

    foreach ($case in $cases) {
        $buildSource = Join-Path $sessionRoot (Join-Path $case.ProgramName 'src')
        New-Item -ItemType Directory -Path $buildSource -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $case.Source 'Main.m3') -Destination $buildSource
        Copy-Item -LiteralPath (Join-Path $case.Source 'm3makefile') -Destination $buildSource

        Write-Output "Building $($case.Name)"
        Push-Location $buildSource
        try {
            & $cm3 -build -keep -DTARGET=M68K_AMIGAOS
            if ($LASTEXITCODE -ne 0) {
                throw "CM3 failed to build $($case.Name)"
            }
        }
        finally {
            Pop-Location
        }

        $programBinary = Join-Path (Split-Path $buildSource -Parent) (Join-Path 'M68K_AMIGAOS' $case.BinaryName)
        if (-not (Test-Path -LiteralPath $programBinary -PathType Leaf)) {
            throw "CM3 did not produce the expected program: $programBinary"
        }

        Write-Output "Testing $($case.Name) on installed $ExpectedInstalledRelease"
        & $invokeInstalled `
            -InstalledSystemDirectory $InstalledSystemDirectory `
            -ProgramBinary $programBinary `
            -ProgramName $case.ProgramName `
            -KickstartRom $KickstartRom `
            -RunRoot (Join-Path $sessionRoot 'runs') `
            -XdfTool $xdfTool `
            -StripTool $stripTool `
            -WinUAESourceLinux $WinUAESourceLinux `
            -WinUAEBuildLinux $WinUAEBuildLinux `
            -ExpectedResult $case.ExpectedResult `
            -ExpectedKickstartVersion $ExpectedKickstartVersion `
            -ExpectedInstalledRelease $ExpectedInstalledRelease `
            -GuestArguments $case.GuestArguments
    }
}
finally {
    $env:CM3_INSTALL = $originalInstall
    $env:M3CONFIG = $originalConfig
    $env:PATH = $originalPath
}

Write-Output "Installed $ExpectedInstalledRelease matrix passed: $sessionRoot"
