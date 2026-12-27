param(
    [Parameter(Mandatory = $true)]
    [string]$InstalledSystemDirectory,

    [Parameter(Mandatory = $true)]
    [string]$ProgramAdf,

    [Parameter(Mandatory = $true)]
    [string]$KickstartRom,

    [Parameter(Mandatory = $true)]
    [string]$RunRoot,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [Parameter(Mandatory = $true)]
    [string[]]$ExpectedLines,

    [string[]]$ExpectedFragments,

    [string]$InputText,

    [string]$GuestCommand = 'C:Execute DF1:RunCM3',

    [Nullable[int]]$ExpectedShellReturnCode,

    [string]$ProfileTemplate = (Join-Path $PSScriptRoot 'wb32-installed.uae.in'),

    [string]$ExpectedInstalledRelease = 'Release 3.2',

    [string]$ExpectedKickstartVersion = '47.96',

    [ValidateSet('null-video', 'dummy-audio')]
    [string]$EmulatorVariant = 'null-video',

    [ValidateRange(1, 3600)]
    [int]$TimeoutSeconds = 180,

    [ValidateRange(1, 65535)]
    [int]$GdbPort = 32347
)

$ErrorActionPreference = 'Stop'

function Convert-ToWslPath {
    param([string]$WindowsPath)

    $resolvedPath = [System.IO.Path]::GetFullPath($WindowsPath)
    $convertedPath = & wsl.exe --exec wslpath -a -u $resolvedPath
    if ($LASTEXITCODE -ne 0 -or -not $convertedPath) {
        throw "WSL could not convert this path: $resolvedPath"
    }
    return ($convertedPath -join '').Trim()
}

function Replace-RequiredText {
    param(
        [string]$Content,
        [string]$OldText,
        [string]$NewText
    )

    if (-not $Content.Contains($OldText)) {
        throw "The WinUAE profile is missing: $OldText"
    }
    return $Content.Replace($OldText, $NewText)
}

foreach ($required in @(
    $ProgramAdf,
    $KickstartRom,
    $ProfileTemplate,
    (Join-Path $InstalledSystemDirectory 'S\Startup-sequence'),
    (Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release'),
    (Join-Path $PSScriptRoot 'run-output-wsl.sh')
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}
if ((Get-Content -LiteralPath (Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release') -Raw).Trim() -cne $ExpectedInstalledRelease) {
    throw "The installed system is not the expected release: $ExpectedInstalledRelease"
}
if ($ExpectedLines.Count -eq 0) {
    throw 'At least one program success line is required'
}

$runId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
$runDirectory = Join-Path ([System.IO.Path]::GetFullPath($RunRoot)) $runId
$systemCopy = Join-Path $runDirectory 'system'
$resultsDirectory = Join-Path $runDirectory 'results'
$programDisk = Join-Path $runDirectory 'program-df1.adf'
$configuration = Join-Path $runDirectory 'headless.uae'

New-Item -ItemType Directory -Path $runDirectory, $resultsDirectory -Force | Out-Null

# Keep the user's installed drive and the source ADF unchanged.
Copy-Item -LiteralPath $InstalledSystemDirectory -Destination $systemCopy -Recurse
Copy-Item -LiteralPath $ProgramAdf -Destination $programDisk

$ascii = [System.Text.Encoding]::ASCII
[System.IO.File]::WriteAllText((Join-Path $systemCopy 'StartedMarker'), "CM3_STARTED`n", $ascii)
[System.IO.File]::WriteAllText((Join-Path $systemCopy 'DoneMarker'), "CM3_DONE`n", $ascii)
if (-not $GuestCommand) {
    $GuestCommand = 'C:Execute DF1:RunCM3'
}
$guestRunCommand = "$GuestCommand >CM3OUT:Output"
if ($InputText) {
    [System.IO.File]::WriteAllText((Join-Path $resultsDirectory 'Input'), "$InputText`n", $ascii)
    $guestRunCommand = "$GuestCommand <CM3OUT:Input >CM3OUT:Output"
}
$startupCommands = @(
    'FailAt 999',
    'C:Version >CM3OUT:BootInfo',
    'C:Copy SYS:StartedMarker CM3OUT:Started',
    $guestRunCommand
)
if ($null -ne $ExpectedShellReturnCode) {
    $startupCommands += 'C:Echo "CM3 Shell RC is $RC" >CM3OUT:ExitCode'
}
$startupCommands += 'C:Copy SYS:DoneMarker CM3OUT:Done'
$startup = $startupCommands -join "`n"
[System.IO.File]::WriteAllText((Join-Path $systemCopy 'S\User-Startup'), "$startup`n", $ascii)

$systemCopyLinux = Convert-ToWslPath $systemCopy
$programDiskLinux = Convert-ToWslPath $programDisk
$resultsLinux = Convert-ToWslPath $resultsDirectory
$configurationLinux = Convert-ToWslPath $configuration
$romLinux = Convert-ToWslPath $KickstartRom
$runnerLinux = Convert-ToWslPath (Join-Path $PSScriptRoot 'run-output-wsl.sh')
foreach ($path in @($systemCopyLinux, $programDiskLinux, $resultsLinux, $romLinux)) {
    if ($path -match '[,\r\n]') {
        throw "WinUAE configuration cannot use this path: $path"
    }
}

$profile = [System.IO.File]::ReadAllText($ProfileTemplate)
foreach ($entry in @(
    @{ Pattern = '(?m)^filesystem2=rw,DH0:CM3WB32:[^,\r\n]+,0\r?$'; Replacement = "filesystem2=rw,DH0:CM3WB32:$systemCopyLinux,0" },
    @{ Pattern = '(?m)^uaehf0=dir,rw,DH0:CM3WB32:[^,\r\n]+,0\r?$'; Replacement = "uaehf0=dir,rw,DH0:CM3WB32:$systemCopyLinux,0" }
)) {
    if (-not [regex]::IsMatch($profile, $entry.Pattern)) {
        throw "The WinUAE profile has no installed drive entry matching $($entry.Pattern)"
    }
    $profile = [regex]::Replace($profile, $entry.Pattern, $entry.Replacement)
}
if (-not [regex]::IsMatch($profile, '(?m)^kickstart_rom_file=.+$')) {
    throw 'The WinUAE profile has no Kickstart ROM path'
}
$profile = [regex]::Replace($profile, '(?m)^kickstart_rom_file=.+$', "kickstart_rom_file=$romLinux")
$profile = [regex]::Replace($profile, '(?m)^kickstart_rom_file_id=.*\r?\n', '')
$profile = Replace-RequiredText $profile 'floppy1type=-1' "floppy1type=0`nfloppy1wp=false"
$profile = Replace-RequiredText $profile 'nr_floppies=1' 'nr_floppies=2'
$profile = Replace-RequiredText $profile 'gdb_port=32346' "gdb_port=$GdbPort"
$profile = [System.Text.RegularExpressions.Regex]::Replace(
    $profile,
    '(?m)^floppy1=\r?$',
    "floppy1=$programDiskLinux"
)
$profile += "`nfilesystem2=rw,DH1:CM3OUT:$resultsLinux,-128`n"
$profile += "uaehf1=dir,rw,DH1:CM3OUT:$resultsLinux,-128`n"
[System.IO.File]::WriteAllText($configuration, $profile, $ascii)

$manifest = [ordered]@{
    InstalledRelease = $ExpectedInstalledRelease
    InstalledSystemDirectory = [System.IO.Path]::GetFullPath($InstalledSystemDirectory)
    InstalledStartupSHA256 = (Get-FileHash -LiteralPath (Join-Path $InstalledSystemDirectory 'S\Startup-sequence') -Algorithm SHA256).Hash
    ProgramAdfSHA256 = (Get-FileHash -LiteralPath $ProgramAdf -Algorithm SHA256).Hash
    PreparedProgramAdfSHA256 = (Get-FileHash -LiteralPath $programDisk -Algorithm SHA256).Hash
    KickstartRomSHA256 = (Get-FileHash -LiteralPath $KickstartRom -Algorithm SHA256).Hash
    ExpectedKickstartVersion = $ExpectedKickstartVersion
    EmulatorVariant = $EmulatorVariant
    ExpectedLines = $ExpectedLines
    ExpectedFragments = $ExpectedFragments
    InputText = $InputText
    GuestCommand = $GuestCommand
    ExpectedShellReturnCode = $ExpectedShellReturnCode
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $runDirectory 'manifest.json')

Write-Output "Installed $ExpectedInstalledRelease ADF run: $runDirectory"
& wsl.exe --exec bash $runnerLinux `
    $WinUAESourceLinux `
    $WinUAEBuildLinux `
    $configurationLinux `
    $resultsLinux `
    $ExpectedKickstartVersion `
    $TimeoutSeconds `
    $EmulatorVariant
if ($LASTEXITCODE -ne 0) {
    throw "Installed $ExpectedInstalledRelease ADF run failed. Inspect $runDirectory"
}

$outputFile = Join-Path $resultsDirectory 'Output'
$outputLines = @(Get-Content -LiteralPath $outputFile | ForEach-Object { $_.TrimEnd("`r") })
foreach ($expected in $ExpectedLines) {
    if ($outputLines -cnotcontains $expected) {
        throw "Expected Shell output is missing: $expected. Inspect $outputFile"
    }
}
foreach ($fragment in $ExpectedFragments) {
    if (-not (Select-String -LiteralPath $outputFile -SimpleMatch -CaseSensitive -Pattern $fragment -Quiet)) {
        throw "Expected Shell output fragment is missing: $fragment. Inspect $outputFile"
    }
}
if ($null -ne $ExpectedShellReturnCode) {
    $expectedExitLine = "CM3 Shell RC is $ExpectedShellReturnCode"
    $actualExitLine = (Get-Content -LiteralPath (Join-Path $resultsDirectory 'ExitCode') -Raw).Trim()
    if ($actualExitLine -cne $expectedExitLine) {
        throw "Unexpected Shell return code: $actualExitLine. Inspect $resultsDirectory"
    }
}
foreach ($failureText in @('failed at', 'Unable to load', 'Program aborted', 'Invalid argument')) {
    if (Select-String -LiteralPath $outputFile -SimpleMatch -Pattern $failureText -Quiet) {
        throw "Unexpected Shell output contains: $failureText. Inspect $outputFile"
    }
}

Write-Output "Installed $ExpectedInstalledRelease ADF smoke test passed: $runDirectory"
