param(
    [Parameter(Mandatory = $true)]
    [string]$Cm3Prefix,

    [Parameter(Mandatory = $true)]
    [string]$AmigaGccBin,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,

    [string]$VolamosLinuxPath
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $PSScriptRoot '..\..\..')
)
$sourceDirectory = Join-Path ([System.IO.Path]::GetFullPath($OutputDirectory)) 'src'
$buildDirectory = Join-Path (Split-Path $sourceDirectory -Parent) 'M68K_AMIGAOS'
$cm3 = Join-Path $Cm3Prefix 'bin\cm3.exe'
$config = Join-Path $repositoryRoot 'm3-sys\cminstall\src\config\M68K_AMIGAOS'
$installedCore = Join-Path $Cm3Prefix 'pkg\m3core\M68K_AMIGAOS\libm3core.a'
$executable = Join-Path $buildDirectory 'amiga-libm3-file-smoke'
$testArguments = @('cm3-alpha', 'two words', '@M3cm3probe=ok')

foreach ($required in @($cm3, $config, $installedCore)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}

New-Item -ItemType Directory -Path $sourceDirectory -Force | Out-Null
foreach ($name in @('Main.m3', 'm3makefile')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot "src\$name") -Destination (Join-Path $sourceDirectory $name) -Force
}

$originalInstall = $env:CM3_INSTALL
$originalConfig = $env:M3CONFIG
$originalPath = $env:PATH

try {
    $env:CM3_INSTALL = [System.IO.Path]::GetFullPath($Cm3Prefix)
    $env:M3CONFIG = $config
    $env:PATH = "$AmigaGccBin;$originalPath"

    foreach ($package in @('amigaos', 'libm3')) {
        $packageSource = Join-Path $repositoryRoot "m3-libs\$package\src"
        Push-Location $packageSource
        try {
            & $cm3 -build -keep -DTARGET=M68K_AMIGAOS
            if ($LASTEXITCODE -ne 0) {
                throw "CM3 failed to build $package"
            }

            & $cm3 -ship -DTARGET=M68K_AMIGAOS
            if ($LASTEXITCODE -ne 0) {
                throw "CM3 failed to ship $package to the private prefix"
            }
        }
        finally {
            Pop-Location
        }
    }

    Push-Location $sourceDirectory
    try {
        & $cm3 -build -keep -DTARGET=M68K_AMIGAOS
        if ($LASTEXITCODE -ne 0) {
            throw 'CM3 failed to build the libm3 file smoke program'
        }
    }
    finally {
        Pop-Location
    }

    if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) {
        throw "Expected executable is missing: $executable"
    }

    Write-Output "libm3 file smoke program built: $executable"

    if ($VolamosLinuxPath) {
        $linuxExecutable = (& wsl --exec wslpath -a $executable).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw 'WSL could not convert the Amiga executable path'
        }

        Push-Location (Split-Path $sourceDirectory -Parent)
        try {
            $result = & wsl --exec $VolamosLinuxPath --no-config --cpu 68000 $linuxExecutable @testArguments
            if ($LASTEXITCODE -ne 0) {
                throw "libm3 file smoke program failed under volamos: $result"
            }
        }
        finally {
            Pop-Location
        }

        $resultText = $result -join "`n"
        if ($resultText -notmatch 'CM3 quoted arguments passed' -or
            $resultText -notmatch 'CM3 runtime arguments passed' -or
            $resultText -notmatch 'CM3 command arguments passed' -or
            $resultText -notmatch 'CM3 read handle status passed' -or
            $resultText -notmatch 'CM3 write handle status passed' -or
            $resultText -notmatch 'CM3 libm3 file passed') {
            throw "libm3 file smoke output was incomplete: $resultText"
        }

        Write-Output $result
    }
}
finally {
    $env:CM3_INSTALL = $originalInstall
    $env:M3CONFIG = $originalConfig
    $env:PATH = $originalPath
}
