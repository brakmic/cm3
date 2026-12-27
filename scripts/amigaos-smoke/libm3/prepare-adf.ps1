[CmdletBinding(DefaultParameterSetName = 'Workbench')]
param(
    [Parameter(Mandatory = $true)]
    [string]$XdfTool,

    [Parameter(Mandatory = $true)]
    [string]$StripTool,

    [Parameter(Mandatory = $true)]
    [string]$Executable,

    [Parameter(Mandatory = $true, ParameterSetName = 'Bundled')]
    [string]$MathIeeeDoubBasLibrary,

    [Parameter(Mandatory = $true, ParameterSetName = 'Bundled')]
    [string]$MathIeeeDoubTransLibrary,

    [Parameter(ParameterSetName = 'Bundled')]
    [string]$MathIeeeSingBasLibrary,

    [Parameter(Mandatory = $true, ParameterSetName = 'Workbench')]
    [switch]$UseWorkbenchLibraries,

    [switch]$MeasureMemory,

    [Parameter(Mandatory = $true)]
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

foreach ($required in @(
    $XdfTool,
    $StripTool,
    $Executable
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

if ($PSCmdlet.ParameterSetName -eq 'Bundled') {
    foreach ($library in @(
        $MathIeeeDoubBasLibrary,
        $MathIeeeDoubTransLibrary,
        $MathIeeeSingBasLibrary
    )) {
        if ($library -and -not (Test-Path -LiteralPath $library -PathType Leaf)) {
            throw "Math library is missing: $library"
        }
    }
}

$image = [System.IO.Path]::GetFullPath($OutputPath)
if (Test-Path -LiteralPath $image) {
    throw "Choose a new ADF path so an existing disk is preserved: $image"
}

New-Item -ItemType Directory -Path (Split-Path $image -Parent) -Force | Out-Null
$strippedExecutable = [System.IO.Path]::GetTempFileName()
$launcher = [System.IO.Path]::GetTempFileName()

try {
    $launcherText = 'DF1:amiga-libm3-file-smoke cm3-alpha "two words" @M3cm3probe=ok' + "`n"
    if ($PSCmdlet.ParameterSetName -eq 'Bundled') {
        $launcherText = "Assign LIBS: DF1:libs`n$launcherText"
    }
    if ($MeasureMemory) {
        $launcherText = "Avail`n$launcherText" + "Avail`n"
    }

    [System.IO.File]::WriteAllText(
        $launcher,
        $launcherText,
        [System.Text.Encoding]::ASCII
    )

    Copy-Item -LiteralPath $Executable -Destination $strippedExecutable -Force
    & $StripTool $strippedExecutable
    if ($LASTEXITCODE -ne 0) {
        throw "Could not strip the Amiga executable: $Executable"
    }

    if ($PSCmdlet.ParameterSetName -eq 'Workbench') {
        & $XdfTool $image format CM3Program + `
            write $strippedExecutable amiga-libm3-file-smoke + info
        if ($LASTEXITCODE -ne 0) {
            throw "xdftool failed to prepare the CM3 program disk: $image"
        }
    }
    else {
        & (Join-Path $PSScriptRoot '..\runtime\prepare-adf.ps1') `
            -XdfTool $XdfTool `
            -Executable $strippedExecutable `
            -MathIeeeDoubBasLibrary $MathIeeeDoubBasLibrary `
            -OutputPath $image `
            -ProgramName 'amiga-libm3-file-smoke'

        & $XdfTool $image write $MathIeeeDoubTransLibrary `
            libs/mathieeedoubtrans.library + info
        if ($LASTEXITCODE -ne 0) {
            throw "xdftool failed to add mathieeedoubtrans.library: $image"
        }

        if ($MathIeeeSingBasLibrary) {
            & $XdfTool $image write $MathIeeeSingBasLibrary `
                libs/mathieeesingbas.library + info
            if ($LASTEXITCODE -ne 0) {
                throw "xdftool failed to add mathieeesingbas.library: $image"
            }
        }
    }

    & $XdfTool $image write $launcher RunCM3 + info
    if ($LASTEXITCODE -ne 0) {
        throw "xdftool failed to add the DF1 launcher: $image"
    }

    Write-Output "libm3 file smoke disk prepared: $image"
    Write-Output 'Run from the Workbench Shell with: Execute DF1:RunCM3'
}
finally {
    Remove-Item -LiteralPath $strippedExecutable -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $launcher -ErrorAction SilentlyContinue
}
