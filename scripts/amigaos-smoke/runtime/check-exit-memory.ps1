param(
    [Parameter(Mandatory = $true)]
    [string]$AmigaGccBin,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,

    [Parameter(Mandatory = $true)]
    [string]$VolamosLinuxPath
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $PSScriptRoot '..\..\..')
)
$source = Join-Path $PSScriptRoot 'src\ExitMemoryC.c'
$allocator = Join-Path $repositoryRoot 'm3-libs\m3core\src\runtime\AMIGAOS\RTOSc.c'
$coreHeaders = Join-Path $repositoryRoot 'm3-libs\m3core\src'
$output = Join-Path ([System.IO.Path]::GetFullPath($OutputDirectory)) `
    'exit-memory-smoke'
$gcc = Join-Path $AmigaGccBin 'm68k-amigaos-gcc.exe'

foreach ($required in @($source, $allocator, $gcc)) {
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
        -I $coreHeaders -o $output $source $allocator
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not build the Amiga exit memory check'
    }

    $linuxOutput = (& wsl --exec wslpath -a $output).Trim()
    if ($LASTEXITCODE -ne 0) {
        throw 'WSL could not convert the Amiga executable path'
    }

    $result = & wsl --exec $VolamosLinuxPath --no-config --cpu 68000 `
        $linuxOutput
    if ($LASTEXITCODE -ne 0) {
        throw "Amiga exit memory check failed under volamos: $result"
    }
    if (($result -join "`n") -notmatch 'CM3 Amiga exit memory passed') {
        throw "Amiga exit memory output was incomplete: $result"
    }

    Write-Output $result
}
finally {
    $env:PATH = $originalPath
}
