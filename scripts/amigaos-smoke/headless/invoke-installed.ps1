param(
    [Parameter(Mandatory = $true)]
    [string]$InstalledSystemDirectory,

    [Parameter(Mandatory = $true)]
    [string]$ProgramBinary,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$ProgramName,

    [Parameter(Mandatory = $true)]
    [string]$KickstartRom,

    [Parameter(Mandatory = $true)]
    [string]$RunRoot,

    [Parameter(Mandatory = $true)]
    [string]$XdfTool,

    [Parameter(Mandatory = $true)]
    [string]$StripTool,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [Parameter(Mandatory = $true)]
    [string]$ExpectedResult,

    [Parameter(Mandatory = $true)]
    [string]$ExpectedKickstartVersion,

    [string]$GuestArguments = 'HEADLESS-RESULT',

    [string]$ProfileTemplate = (Join-Path $PSScriptRoot 'wb32-installed.uae.in'),

    [string]$ExpectedInstalledRelease = 'Release 3.2',

    [switch]$CaptureMemory,

    [ValidateRange(1, 3600)]
    [int]$TimeoutSeconds = 240,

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
    $ProgramBinary,
    $KickstartRom,
    $XdfTool,
    $StripTool,
    $ProfileTemplate,
    (Join-Path $InstalledSystemDirectory 'S\Startup-sequence'),
    (Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release'),
    (Join-Path $PSScriptRoot 'run-wsl.sh')
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}
if ((Get-Content -LiteralPath (Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release') -Raw).Trim() -cne $ExpectedInstalledRelease) {
    throw "The installed system is not the expected release: $ExpectedInstalledRelease"
}
if ($ProgramName.Length -gt 30 -or $ExpectedResult -match '[\r\n]' -or $GuestArguments -match '[\r\n]') {
    throw 'The program name or expected result is not suitable for an AmigaDOS command'
}

$runId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
$runDirectory = Join-Path ([System.IO.Path]::GetFullPath($RunRoot)) $runId
$systemCopy = Join-Path $runDirectory 'system'
$resultsDirectory = Join-Path $runDirectory 'results'
$programDisk = Join-Path $runDirectory 'program-df1.adf'
$strippedProgram = Join-Path $runDirectory $ProgramName
$configuration = Join-Path $runDirectory 'headless.uae'

New-Item -ItemType Directory -Path $runDirectory, $resultsDirectory -Force | Out-Null

# Each run gets its own OS drive. The installed base stays available for other work.
Copy-Item -LiteralPath $InstalledSystemDirectory -Destination $systemCopy -Recurse
Copy-Item -LiteralPath $ProgramBinary -Destination $strippedProgram
& $StripTool $strippedProgram
if ($LASTEXITCODE -ne 0) {
    throw "Could not strip the CM3 program: $ProgramBinary"
}

$ascii = [System.Text.Encoding]::ASCII
[System.IO.File]::WriteAllText((Join-Path $systemCopy 'StartedMarker'), "CM3_STARTED`n", $ascii)
[System.IO.File]::WriteAllText((Join-Path $systemCopy 'DoneMarker'), "CM3_DONE`n", $ascii)
$startupCommands = @(
    'FailAt 999',
    'C:Version >CM3OUT:BootInfo',
    'C:Copy SYS:StartedMarker CM3OUT:Started'
)
if ($CaptureMemory) {
    $startupCommands += 'C:Avail >CM3OUT:MemoryBefore'
}
$startupCommands += "DF1:$ProgramName $GuestArguments"
if ($CaptureMemory) {
    $startupCommands += 'C:Avail >CM3OUT:MemoryAfter'
}
$startupCommands += 'C:Copy SYS:DoneMarker CM3OUT:Done'
$startup = $startupCommands -join "`n"
[System.IO.File]::WriteAllText((Join-Path $systemCopy 'S\User-Startup'), "$startup`n", $ascii)

& $XdfTool $programDisk format CM3Program '+' write $strippedProgram $ProgramName
if ($LASTEXITCODE -ne 0) {
    throw 'Could not create the program disk'
}

$systemCopyLinux = Convert-ToWslPath $systemCopy
$programDiskLinux = Convert-ToWslPath $programDisk
$resultsLinux = Convert-ToWslPath $resultsDirectory
$configurationLinux = Convert-ToWslPath $configuration
$romLinux = Convert-ToWslPath $KickstartRom
$runnerLinux = Convert-ToWslPath (Join-Path $PSScriptRoot 'run-wsl.sh')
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
    ProgramBinarySHA256 = (Get-FileHash -LiteralPath $ProgramBinary -Algorithm SHA256).Hash
    PreparedProgramDiskSHA256 = (Get-FileHash -LiteralPath $programDisk -Algorithm SHA256).Hash
    KickstartRomSHA256 = (Get-FileHash -LiteralPath $KickstartRom -Algorithm SHA256).Hash
    GuestArguments = $GuestArguments
    ExpectedResult = $ExpectedResult
    ExpectedKickstartVersion = $ExpectedKickstartVersion
    CaptureMemory = [bool]$CaptureMemory
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $runDirectory 'manifest.json')

Write-Output "Installed $ExpectedInstalledRelease run: $runDirectory"
& wsl.exe --exec bash $runnerLinux `
    $WinUAESourceLinux `
    $WinUAEBuildLinux `
    $configurationLinux `
    $resultsLinux `
    $ExpectedResult `
    $ExpectedKickstartVersion `
    $TimeoutSeconds
if ($LASTEXITCODE -ne 0) {
    throw "Installed $ExpectedInstalledRelease smoke test failed. Inspect $runDirectory"
}

Write-Output "Installed $ExpectedInstalledRelease smoke test passed: $runDirectory"
