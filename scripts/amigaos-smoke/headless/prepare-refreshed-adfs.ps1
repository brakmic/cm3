param(
    [Parameter(Mandatory = $true)]
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$Cm3Prefix,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,

    [string]$SourceMediaDirectory
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
$toolchainRoot = [System.IO.Path]::GetFullPath($ToolchainRoot)
$cm3Prefix = [System.IO.Path]::GetFullPath($Cm3Prefix)
$outputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not $SourceMediaDirectory) {
    $SourceMediaDirectory = Join-Path $repositoryRoot 'scripts\amigaos-smoke\media\current'
}
$sourceMedia = [System.IO.Path]::GetFullPath($SourceMediaDirectory)
$outputMedia = Join-Path $outputDirectory 'media'
$cm3 = Join-Path $cm3Prefix 'bin\cm3.exe'
$xdfTool = Join-Path $toolchainRoot 'windows\amitools-venv\Scripts\xdftool.exe'
$stripTool = Join-Path $toolchainRoot 'windows\amiga-gcc\bin\m68k-amigaos-strip.exe'
$config = Join-Path $repositoryRoot 'm3-sys\cminstall\src\config\M68K_AMIGAOS'
$gccBin = Join-Path $toolchainRoot 'windows\amiga-gcc\bin'
$coreArchive = Join-Path $cm3Prefix 'pkg\m3core\M68K_AMIGAOS\libm3core.a'

$programs = @(
    @{ Source = 'minimal'; Executable = 'amiga-minimal-hello'; Adfs = @('cm3-minimal-runtime-control-v1-df1.adf') },
    @{ Source = 'exec-memory'; Executable = 'amiga-exec-memory-control'; Adfs = @('cm3-exec-memory-v1-wb204-df1.adf') },
    @{ Source = 'time-status'; Executable = 'amiga-file-time-control'; Adfs = @('cm3-file-time-control-v1-df1.adf') },
    @{ Source = 'math-double'; Executable = 'amiga-math-double-smoke'; Adfs = @('cm3-math-double-v1-wb204-df1.adf') },
    @{ Source = 'audio-channel'; Executable = 'amiga-audio-channel-control'; Adfs = @('cm3-audio-channel-v1-wb204-df1.adf') },
    @{ Source = 'audio-playback'; Executable = 'amiga-audio-playback-smoke'; Adfs = @('cm3-audio-playback-v1-wb204-df1.adf') },
    @{ Source = 'stdio'; Executable = 'CM3Stdio'; Adfs = @('cm3-libm3-stdio-v1-wb204-df1.adf') },
    @{ Source = 'stdio-input'; Executable = 'CM3Stdio'; Adfs = @('cm3-libm3-stdin-v1-wb204-df1.adf') },
    @{ Source = 'libm3'; Executable = 'amiga-libm3-file-smoke'; Adfs = @('cm3-libm3-handle-status-v36-df1-20261220.adf', 'cm3-libm3-close-status-v1-df1.adf') },
    @{ Source = 'stdio-exit-flush'; Executable = 'CM3ExitFlush'; Adfs = @('cm3-libm3-exit-flush-v1-wb204-df1.adf') },
    @{ Source = 'unsupported-process'; Executable = 'CM3Unsupported'; Adfs = @('cm3-unsupported-process-v1-wb204-df1.adf') },
    @{ Source = 'process-exit'; Executable = 'CM3ExitStatus'; Adfs = @('cm3-process-exit-status-v3-diagnostic-wb204-df1.adf') }
)

foreach ($required in @($cm3, $xdfTool, $stripTool, $config, $coreArchive)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required build input is missing: $required"
    }
}

New-Item -ItemType Directory -Path $outputMedia -Force | Out-Null
$originalInstall = $env:CM3_INSTALL
$originalConfig = $env:M3CONFIG
$originalPath = $env:PATH
$manifest = @()

try {
    $env:CM3_INSTALL = $cm3Prefix
    $env:M3CONFIG = $config
    $env:PATH = "$gccBin;$originalPath"

    foreach ($program in $programs) {
        $source = Join-Path $repositoryRoot "scripts\amigaos-smoke\$($program.Source)\src"
        $buildSource = Join-Path $outputDirectory "smoke-$($program.Source)\src"
        New-Item -ItemType Directory -Path $buildSource -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $source 'Main.m3') -Destination $buildSource -Force
        Copy-Item -LiteralPath (Join-Path $source 'm3makefile') -Destination $buildSource -Force

        Push-Location $buildSource
        try {
            & $cm3 -build -keep -DTARGET=M68K_AMIGAOS
            if ($LASTEXITCODE -ne 0) {
                throw "CM3 failed to build $($program.Source)"
            }
        }
        finally {
            Pop-Location
        }

        $binary = Join-Path $outputDirectory "smoke-$($program.Source)\M68K_AMIGAOS\$($program.Executable)"
        if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
            throw "CM3 did not produce: $binary"
        }
        $packagedBinaryDirectory = Join-Path $outputDirectory "programs\$($program.Source)"
        New-Item -ItemType Directory -Path $packagedBinaryDirectory -Force | Out-Null
        $packagedBinary = Join-Path $packagedBinaryDirectory $program.Executable
        Copy-Item -LiteralPath $binary -Destination $packagedBinary -Force
        & $stripTool $packagedBinary
        if ($LASTEXITCODE -ne 0) {
            throw "Could not strip $packagedBinary"
        }

        foreach ($adfName in $program.Adfs) {
            $originalAdf = Join-Path $sourceMedia $adfName
            $refreshedAdf = Join-Path $outputMedia $adfName
            Copy-Item -LiteralPath $originalAdf -Destination $refreshedAdf -Force
            & $xdfTool $refreshedAdf delete $program.Executable
            if ($LASTEXITCODE -ne 0) {
                throw "Could not remove the old program from $adfName"
            }
            & $xdfTool $refreshedAdf write $packagedBinary
            if ($LASTEXITCODE -ne 0) {
                throw "Could not write the rebuilt program to $adfName"
            }

            $manifest += [ordered]@{
                Source = $program.Source
                Executable = $program.Executable
                OriginalAdf = $originalAdf
                OriginalAdfSHA256 = (Get-FileHash -LiteralPath $originalAdf -Algorithm SHA256).Hash
                RefreshedAdf = $refreshedAdf
                RefreshedAdfSHA256 = (Get-FileHash -LiteralPath $refreshedAdf -Algorithm SHA256).Hash
                BinarySHA256 = (Get-FileHash -LiteralPath $packagedBinary -Algorithm SHA256).Hash
                CoreArchiveSHA256 = (Get-FileHash -LiteralPath $coreArchive -Algorithm SHA256).Hash
            }
        }
    }
}
finally {
    $env:CM3_INSTALL = $originalInstall
    $env:M3CONFIG = $originalConfig
    $env:PATH = $originalPath
}

# The rename control is a C program and does not link the Modula-3 runtime.
$renameAdf = 'cm3-dos-rename-control-v1-df1.adf'
$originalRenameAdf = Join-Path $sourceMedia $renameAdf
$refreshedRenameAdf = Join-Path $outputMedia $renameAdf
Copy-Item -LiteralPath $originalRenameAdf -Destination $refreshedRenameAdf -Force
$manifest += [ordered]@{
    Source = 'dos-rename'
    Executable = 'amiga-dos-rename-control'
    OriginalAdf = $originalRenameAdf
    OriginalAdfSHA256 = (Get-FileHash -LiteralPath $originalRenameAdf -Algorithm SHA256).Hash
    RefreshedAdf = $refreshedRenameAdf
    RefreshedAdfSHA256 = (Get-FileHash -LiteralPath $refreshedRenameAdf -Algorithm SHA256).Hash
    BinarySHA256 = $null
    CoreArchiveSHA256 = $null
}
$manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $outputDirectory 'manifest.json')
Write-Output "Refreshed ADFs: $outputMedia"
