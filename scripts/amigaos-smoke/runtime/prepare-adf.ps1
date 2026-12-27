param(
    [Parameter(Mandatory = $true)]
    [string]$XdfTool,

    [Parameter(Mandatory = $true)]
    [string]$Executable,

    [Parameter(Mandatory = $true)]
    [string]$MathIeeeDoubBasLibrary,

    [Parameter(Mandatory = $true)]
    [string]$OutputPath,

    [string]$ProgramName = 'amiga-runtime-smoke'
)

$ErrorActionPreference = 'Stop'

foreach ($required in @($XdfTool, $Executable, $MathIeeeDoubBasLibrary)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

if ($ProgramName -notmatch '^[A-Za-z0-9._-]+$') {
    throw "Program name must be a plain AmigaDOS file name: $ProgramName"
}

$image = [System.IO.Path]::GetFullPath($OutputPath)
if (Test-Path -LiteralPath $image) {
    throw "Choose a new ADF path so an existing disk is preserved: $image"
}

New-Item -ItemType Directory -Path (Split-Path $image -Parent) -Force | Out-Null
$startup = [System.IO.Path]::GetTempFileName()

try {
    [System.IO.File]::WriteAllText(
        $startup,
        "$ProgramName`n",
        [System.Text.Encoding]::ASCII
    )

    # The math library must come from the user's licensed Workbench media.
    & $XdfTool $image format CM3Runtime + `
        boot install boot1x + `
        makedir s + `
        makedir libs + `
        write $Executable $ProgramName + `
        write $startup s/startup-sequence + `
        write $MathIeeeDoubBasLibrary libs/mathieeedoubbas.library + `
        info

    if ($LASTEXITCODE -ne 0) {
        throw "xdftool failed to prepare the Amiga test disk: $image"
    }

    Write-Output "Amiga test disk prepared: $image"
}
finally {
    Remove-Item -LiteralPath $startup -ErrorAction SilentlyContinue
}
