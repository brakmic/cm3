param(
    [Parameter(Mandatory = $true)]
    [string]$XdfTool,

    [Parameter(Mandatory = $true)]
    [string]$StripTool,

    [Parameter(Mandatory = $true)]
    [string]$Executable,

    [Parameter(Mandatory = $true)]
    [string]$OutputPath,

    [string]$ProgramName = 'amiga-intuition-smoke',

    [string]$VolumeLabel = 'CM3Intuition',

    [string]$LauncherText
)

$ErrorActionPreference = 'Stop'

foreach ($required in @($XdfTool, $StripTool, $Executable)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

if ($ProgramName -notmatch '^[A-Za-z0-9._-]+$') {
    throw "Program name must be a plain AmigaDOS file name: $ProgramName"
}
if ($VolumeLabel -notmatch '^[A-Za-z0-9._-]+$') {
    throw "Volume label must be a plain AmigaDOS name: $VolumeLabel"
}

$image = [System.IO.Path]::GetFullPath($OutputPath)
if (Test-Path -LiteralPath $image) {
    throw "Choose a new ADF path so an existing disk is preserved: $image"
}

New-Item -ItemType Directory -Path (Split-Path $image -Parent) -Force | Out-Null
$strippedExecutable = [System.IO.Path]::GetTempFileName()
$launcher = [System.IO.Path]::GetTempFileName()

try {
    if (-not $LauncherText) {
        $LauncherText = "Avail`nDF1:$ProgramName`nAvail`n"
    }
    [System.IO.File]::WriteAllText(
        $launcher,
        $LauncherText,
        [System.Text.Encoding]::ASCII
    )

    Copy-Item -LiteralPath $Executable -Destination $strippedExecutable -Force
    & $StripTool $strippedExecutable
    if ($LASTEXITCODE -ne 0) {
        throw "Could not strip the Amiga executable: $Executable"
    }

    & $XdfTool $image format $VolumeLabel + `
        write $strippedExecutable $ProgramName + `
        write $launcher RunCM3 + info
    if ($LASTEXITCODE -ne 0) {
        throw "xdftool failed to prepare the CM3 program disk: $image"
    }

    Write-Output "CM3 test disk prepared: $image"
    Write-Output 'Run from the Workbench Shell with: Execute DF1:RunCM3'
}
finally {
    Remove-Item -LiteralPath $strippedExecutable -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $launcher -ErrorAction SilentlyContinue
}
