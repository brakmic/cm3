param(
    [Parameter(Mandatory = $true)]
    [string]$XdfTool,

    [Parameter(Mandatory = $true)]
    [string]$StripTool,

    [Parameter(Mandatory = $true)]
    [string]$ProgramBinary,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$ProgramName,

    [Parameter(Mandatory = $true)]
    [string]$WorkbenchAdf,

    [Parameter(Mandatory = $true)]
    [string]$KickstartRom,

    [Parameter(Mandatory = $true)]
    [string]$RunRoot,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [Parameter(Mandatory = $true)]
    [string]$ExpectedResult,

    [Parameter(Mandatory = $true)]
    [string]$ExpectedKickstartVersion,

    [string]$ProfileTemplate = (Join-Path $PSScriptRoot 'wb13.uae.in'),

    [string]$GuestArguments = 'HEADLESS-RESULT',

    [switch]$RunFromProgramDisk,

    [switch]$WritableProgramDisk,

    [ValidateSet('CD', 'C:CD')]
    [string]$ChangeDirectoryCommand = 'CD',

    [ValidateRange(1, 3600)]
    [int]$TimeoutSeconds = 120,

    [ValidateRange(1, 65535)]
    [int]$GdbPort = 32345
)

$ErrorActionPreference = 'Stop'
if ($ProgramName.Length -gt 30) {
    throw 'The AmigaDOS program name must fit in 30 characters'
}
if ($ExpectedResult -match '[\r\n]') {
    throw 'The expected result must be one line'
}
if ($GuestArguments -match '[\r\n]') {
    throw 'Guest arguments must be one line'
}

function Convert-ToWslPath {
    param([string]$WindowsPath)

    $resolvedPath = [System.IO.Path]::GetFullPath($WindowsPath)
    $convertedPath = & wsl.exe --exec wslpath -a -u $resolvedPath
    if ($LASTEXITCODE -ne 0 -or -not $convertedPath) {
        throw "WSL could not convert this path: $resolvedPath"
    }
    return ($convertedPath -join '').Trim()
}

function Invoke-XdfTool {
    param([string[]]$Arguments)

    & $XdfTool @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "xdftool failed with exit code $LASTEXITCODE"
    }
}

$linuxRunner = Join-Path $PSScriptRoot 'run-wsl.sh'
foreach ($required in @(
    $XdfTool,
    $StripTool,
    $ProgramBinary,
    $WorkbenchAdf,
    $KickstartRom,
    $ProfileTemplate,
    $linuxRunner
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

$runId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
$runDirectory = Join-Path ([System.IO.Path]::GetFullPath($RunRoot)) $runId
$resultsDirectory = Join-Path $runDirectory 'results'
New-Item -ItemType Directory -Path $resultsDirectory -Force | Out-Null

$bootDisk = Join-Path $runDirectory 'boot-df0.adf'
$programDisk = Join-Path $runDirectory 'program-df1.adf'
$strippedProgram = Join-Path $runDirectory $ProgramName
$startupFile = Join-Path $runDirectory 'Startup-Sequence'
$startedMarker = Join-Path $runDirectory 'StartedMarker'
$doneMarker = Join-Path $runDirectory 'DoneMarker'
$configuration = Join-Path $runDirectory 'headless.uae'

# Every run uses disk copies and a fresh host result directory.
Copy-Item -LiteralPath $WorkbenchAdf -Destination $bootDisk
Copy-Item -LiteralPath $ProgramBinary -Destination $strippedProgram
& $StripTool $strippedProgram
if ($LASTEXITCODE -ne 0) {
    throw "Could not strip the CM3 program: $ProgramBinary"
}

$ascii = [System.Text.Encoding]::ASCII
$startup = @(
    'C:SetPatch >NIL:',
    'C:Version >CM3OUT:BootInfo',
    'C:Copy DF0:StartedMarker CM3OUT:Started'
)
if ($RunFromProgramDisk) {
    $startup += "$ChangeDirectoryCommand DF1:"
    $startup += 'C:Copy DF0:StartedMarker CM3OUT:DirectoryReady'
}
$startup += "DF1:$ProgramName $GuestArguments"
$startup += 'C:Copy DF0:DoneMarker CM3OUT:Done'
$startup = $startup -join "`n"
[System.IO.File]::WriteAllText($startupFile, "$startup`n", $ascii)
[System.IO.File]::WriteAllText($startedMarker, "CM3_STARTED`n", $ascii)
[System.IO.File]::WriteAllText($doneMarker, "CM3_DONE`n", $ascii)

Invoke-XdfTool @(
    $bootDisk, 'delete', 'S/Startup-Sequence',
    '+', 'write', $startupFile, 'S/Startup-Sequence',
    '+', 'write', $startedMarker, 'StartedMarker',
    '+', 'write', $doneMarker, 'DoneMarker'
)
Invoke-XdfTool @(
    $programDisk, 'format', 'CM3Program',
    '+', 'write', $strippedProgram, $ProgramName,
    '+', 'info'
)

$linuxRom = Convert-ToWslPath $KickstartRom
$linuxBootDisk = Convert-ToWslPath $bootDisk
$linuxProgramDisk = Convert-ToWslPath $programDisk
$linuxResults = Convert-ToWslPath $resultsDirectory
$linuxConfiguration = Convert-ToWslPath $configuration
$linuxRunnerPath = Convert-ToWslPath $linuxRunner

foreach ($path in @($linuxRom, $linuxBootDisk, $linuxProgramDisk, $linuxResults)) {
    if ($path -match '[,\r\n]') {
        throw "WinUAE configuration cannot use this path: $path"
    }
}

$profile = [System.IO.File]::ReadAllText($ProfileTemplate)
$programDiskWriteProtected = if ($WritableProgramDisk) { 'false' } else { 'true' }
$substitutions = @{
    '{{ROM}}' = $linuxRom
    '{{DF0}}' = $linuxBootDisk
    '{{DF1}}' = $linuxProgramDisk
    '{{RESULTS}}' = $linuxResults
    '{{GDB_PORT}}' = $GdbPort.ToString()
    '{{DF1_WRITE_PROTECTED}}' = $programDiskWriteProtected
}
foreach ($placeholder in $substitutions.Keys) {
    $profile = $profile.Replace($placeholder, $substitutions[$placeholder])
}
if ($profile.Contains('{{')) {
    throw 'The WinUAE profile has an unresolved placeholder'
}
if ($profile -notmatch '(?m)^nr_floppies=2\r?$' -or
    $profile -notmatch '(?m)^floppy1type=0\r?$' -or
    $profile -notmatch "(?m)^floppy1wp=$programDiskWriteProtected\r?$") {
    throw 'The WinUAE profile must enable DF1 with the requested write protection'
}
[System.IO.File]::WriteAllText($configuration, $profile, $ascii)

$manifest = [ordered]@{
    WinUAESourceCommit = '877cde8bb3df2c141b5c0847f40da7ca04b30189'
    WinUAESourceLinux = $WinUAESourceLinux
    WinUAEBuildLinux = $WinUAEBuildLinux
    ProgramBinarySHA256 = (Get-FileHash -LiteralPath $ProgramBinary -Algorithm SHA256).Hash
    WorkbenchAdfSHA256 = (Get-FileHash -LiteralPath $WorkbenchAdf -Algorithm SHA256).Hash
    KickstartRomSHA256 = (Get-FileHash -LiteralPath $KickstartRom -Algorithm SHA256).Hash
    PreparedBootAdfSHA256 = (Get-FileHash -LiteralPath $bootDisk -Algorithm SHA256).Hash
    PreparedProgramAdfSHA256 = (Get-FileHash -LiteralPath $programDisk -Algorithm SHA256).Hash
    ExpectedResult = $ExpectedResult
    ExpectedKickstartVersion = $ExpectedKickstartVersion
    GuestArguments = $GuestArguments
    RunFromProgramDisk = [bool]$RunFromProgramDisk
    WritableProgramDisk = [bool]$WritableProgramDisk
    ChangeDirectoryCommand = $ChangeDirectoryCommand
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $runDirectory 'manifest.json')

Write-Output "Headless run directory: $runDirectory"
& wsl.exe --exec bash $linuxRunnerPath `
    $WinUAESourceLinux `
    $WinUAEBuildLinux `
    $linuxConfiguration `
    $linuxResults `
    $ExpectedResult `
    $ExpectedKickstartVersion `
    $TimeoutSeconds
if ($LASTEXITCODE -ne 0) {
    throw "Headless WinUAE smoke test failed. Inspect $runDirectory"
}

Write-Output "Headless smoke test passed: $runDirectory"
