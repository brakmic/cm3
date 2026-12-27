param(
    [Parameter(Mandatory = $true)]
    [string]$InstalledSystemDirectory,

    [Parameter(Mandatory = $true)]
    [string]$ProgramAdf,

    [Parameter(Mandatory = $true)]
    [string]$RunRoot,

    [Parameter(Mandatory = $true)]
    [string]$KickstartRom,

    [string]$ExpectedInstalledRelease = 'Release 3.2',

    [string]$ProfileTemplate = (Join-Path $PSScriptRoot 'wb32-installed.uae.in'),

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
    (Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release')
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}
if ((Get-Content -LiteralPath (Join-Path $InstalledSystemDirectory 'Prefs\Env-Archive\Versions\Release') -Raw).Trim() -cne $ExpectedInstalledRelease) {
    throw "The installed system is not the expected release: $ExpectedInstalledRelease"
}

$runId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
$runDirectory = Join-Path ([System.IO.Path]::GetFullPath($RunRoot)) $runId
$systemCopy = Join-Path $runDirectory 'system'
$programDisk = Join-Path $runDirectory 'program-df1.adf'
$configuration = Join-Path $runDirectory 'headless.uae'

New-Item -ItemType Directory -Path $runDirectory -Force | Out-Null

# Boot a private drive and disk so Workbench writes cannot change the inputs.
Copy-Item -LiteralPath $InstalledSystemDirectory -Destination $systemCopy -Recurse
Copy-Item -LiteralPath $ProgramAdf -Destination $programDisk

$systemCopyLinux = Convert-ToWslPath $systemCopy
$programDiskLinux = Convert-ToWslPath $programDisk
$configurationLinux = Convert-ToWslPath $configuration
$romLinux = Convert-ToWslPath $KickstartRom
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
[System.IO.File]::WriteAllText($configuration, $profile, [System.Text.Encoding]::ASCII)

$manifest = [ordered]@{
    InstalledRelease = $ExpectedInstalledRelease
    InstalledSystemDirectory = [System.IO.Path]::GetFullPath($InstalledSystemDirectory)
    InstalledStartupSHA256 = (Get-FileHash -LiteralPath (Join-Path $InstalledSystemDirectory 'S\Startup-sequence') -Algorithm SHA256).Hash
    ProgramAdfSHA256 = (Get-FileHash -LiteralPath $ProgramAdf -Algorithm SHA256).Hash
    PreparedProgramAdfSHA256 = (Get-FileHash -LiteralPath $programDisk -Algorithm SHA256).Hash
    KickstartRomSHA256 = (Get-FileHash -LiteralPath $KickstartRom -Algorithm SHA256).Hash
    GdbPort = $GdbPort
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $runDirectory 'manifest.json')

Write-Output "RunDirectory=$runDirectory"
Write-Output "ConfigurationLinux=$configurationLinux"
