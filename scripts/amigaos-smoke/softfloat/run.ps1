param(
    [Parameter(Mandatory = $true)]
    [string]$Cm3Prefix,

    [Parameter(Mandatory = $true)]
    [string]$AmigaGccBin,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,

    [Parameter(Mandatory = $true)]
    [string]$VolamosLinuxPath
)

$ErrorActionPreference = 'Stop'

$source = Join-Path $PSScriptRoot 'SoftFloatC.c'
$archive = Join-Path $Cm3Prefix 'pkg\m3core\M68K_AMIGAOS\libm3core.a'
$gcc = Join-Path $AmigaGccBin 'm68k-amigaos-gcc.exe'
$nm = Join-Path $AmigaGccBin 'm68k-amigaos-nm.exe'
$output = Join-Path ([System.IO.Path]::GetFullPath($OutputDirectory)) `
    'softfloat-smoke'

foreach ($required in @($source, $archive, $gcc, $nm)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

New-Item -ItemType Directory -Path (Split-Path $output -Parent) -Force |
    Out-Null

$originalPath = $env:PATH
try {
    $env:PATH = "$AmigaGccBin;$originalPath"
    & $gcc -m68000 -msoft-float -mcrt=nix13 -O2 `
        -o $output $source $archive
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not build the Amiga software float check'
    }

    $symbols = (& $nm $output) -join "`n"
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not inspect the Amiga software float executable'
    }
    foreach ($helper in @('addsf3', 'subsf3', 'mulsf3', 'divsf3')) {
        if ($symbols -notmatch "(?m)^\S+ T ___$helper`$") {
            throw "The executable does not define the compiler-rt $helper helper"
        }
    }
    if ($symbols -match 'MathIeeeSingBasBase') {
        throw 'The executable still depends on mathieeesingbas.library'
    }

    $linuxOutput = (& wsl --exec wslpath -a $output).Trim()
    if ($LASTEXITCODE -ne 0) {
        throw 'WSL could not convert the Amiga executable path'
    }

    $result = & wsl --exec $VolamosLinuxPath --no-config --cpu 68000 `
        $linuxOutput
    if ($LASTEXITCODE -ne 0) {
        throw "Amiga software float check failed under volamos: $result"
    }
    if (($result -join "`n") -notmatch 'CM3 Amiga software float passed') {
        throw "Amiga software float output was incomplete: $result"
    }

    Write-Output $result
}
finally {
    $env:PATH = $originalPath
}
