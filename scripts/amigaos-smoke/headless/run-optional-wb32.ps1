param(
    [string]$InstalledSystemDirectory = $env:CM3_WB32_SYSTEM,

    [string]$KickstartRom = $env:CM3_WB32_ROM,

    [string]$WinUAESourceLinux = $env:CM3_WINUAE_SOURCE_LINUX,

    [string]$WinUAEBuildLinux = $env:CM3_WINUAE_BUILD_LINUX,

    [string]$RunRoot,

    [string[]]$Only,

    [ValidateSet('null-video', 'dummy-audio')]
    [string]$EmulatorVariant = 'null-video'
)

$ErrorActionPreference = 'Stop'

if (-not $InstalledSystemDirectory -or
    -not (Test-Path -LiteralPath $InstalledSystemDirectory -PathType Container)) {
    Write-Output 'SKIP Workbench 3.2 tests: no installed drive was supplied'
    return
}
if (-not $KickstartRom -or
    -not (Test-Path -LiteralPath $KickstartRom -PathType Leaf)) {
    Write-Output 'SKIP Workbench 3.2 tests: no Kickstart ROM was supplied'
    return
}
if (-not $WinUAESourceLinux -or -not $WinUAEBuildLinux) {
    throw 'Set the WinUAE source and build directories in WSL before running Workbench tests'
}

$releaseFile = Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release'
if (-not (Test-Path -LiteralPath $releaseFile -PathType Leaf)) {
    throw "The supplied drive has no Workbench release marker: $releaseFile"
}

$release = (Get-Content -LiteralPath $releaseFile -Raw).Trim()
switch -CaseSensitive ($release) {
    'Release 3.2' { $kickstartVersion = '47.96' }
    'Release 3.2.1' { $kickstartVersion = '47.102' }
    default { throw "The supplied drive has an unsupported release: $release" }
}

$matrix = Join-Path $PSScriptRoot 'run-installed-adf-matrix.ps1'
$arguments = @{
    InstalledSystemDirectory = $InstalledSystemDirectory
    KickstartRom = $KickstartRom
    WinUAESourceLinux = $WinUAESourceLinux
    WinUAEBuildLinux = $WinUAEBuildLinux
    ExpectedInstalledRelease = $release
    ExpectedKickstartVersion = $kickstartVersion
    EmulatorVariant = $EmulatorVariant
    DirectLaunch = $true
}
if ($RunRoot) {
    $arguments.RunRoot = $RunRoot
}
if ($Only) {
    $arguments.Only = $Only
}

Write-Output "Running CM3 tests on $release"
& $matrix @arguments
Write-Output "PASS CM3 tests on $release"
