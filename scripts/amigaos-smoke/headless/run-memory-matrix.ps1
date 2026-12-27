param(
    [Parameter(Mandatory = $true)]
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$InstalledSystemDirectory,

    [Parameter(Mandatory = $true)]
    [string]$KickstartRom,

    [Parameter(Mandatory = $true)]
    [string]$OSVersionBinary,

    [Parameter(Mandatory = $true)]
    [string]$FileBinary,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [Parameter(Mandatory = $true)]
    [string]$RunRoot,

    [string]$ProfileTemplate = (Join-Path $PSScriptRoot 'wb32-installed.uae.in'),

    [string]$ExpectedInstalledRelease = 'Release 3.2.1',

    [string]$ExpectedKickstartVersion = '47.102',

    [string]$ExpectedExecVersion = '47.8',

    [int[]]$FastMemoryMiB = @(0, 1, 2, 4, 8),

    [ValidateRange(1, 3600)]
    [int]$TimeoutSeconds = 90,

    [ValidateRange(1, 65535)]
    [int]$GdbPort = 32347
)

$ErrorActionPreference = 'Stop'

$toolchainRoot = [System.IO.Path]::GetFullPath($ToolchainRoot)
$runRoot = [System.IO.Path]::GetFullPath($RunRoot)
$invokeInstalled = Join-Path $PSScriptRoot 'invoke-installed.ps1'
$xdfTool = Join-Path $toolchainRoot 'windows\amitools-venv\Scripts\xdftool.exe'
$stripTool = Join-Path $toolchainRoot 'windows\amiga-gcc\bin\m68k-amigaos-strip.exe'

foreach ($required in @($InstalledSystemDirectory, $KickstartRom, $OSVersionBinary,
                        $FileBinary, $ProfileTemplate, $invokeInstalled, $xdfTool,
                        $stripTool)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Required input is missing: $required"
    }
}

$profileText = [System.IO.File]::ReadAllText($ProfileTemplate)
if (-not [regex]::IsMatch($profileText, '(?m)^fastmem_size=\d+\r?$')) {
    throw 'The profile has no fastmem_size setting'
}

function Read-OptionalResult {
    param([string]$Path)

    if ($Path -and (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return (Get-Content -LiteralPath $Path -Raw).Trim()
    }
    return $null
}

$cases = @(
    @{
        Name = 'OSVersion'
        Binary = $OSVersionBinary
        ProgramName = 'CM3OSVersion'
        Arguments = 'HEADLESS-RESULT'
        Expected = "PASS $ExpectedExecVersion"
    },
    @{
        Name = 'File'
        Binary = $FileBinary
        ProgramName = 'CM3File'
        Arguments = 'cm3-alpha "two words" @M3cm3probe=ok @M3headless=1'
        Expected = 'PASS libm3 file'
    }
)

New-Item -ItemType Directory -Path $runRoot -Force | Out-Null
$summary = @()

foreach ($fastMemory in $FastMemoryMiB) {
    if ($fastMemory -lt 0) {
        throw 'Fast memory sizes must be nonnegative'
    }

    $profilePath = Join-Path $runRoot "profile-fast-$fastMemory.uae"
    $configuredProfile = [regex]::Replace(
        $profileText,
        '(?m)^fastmem_size=\d+\r?$',
        "fastmem_size=$fastMemory"
    )
    [System.IO.File]::WriteAllText($profilePath, $configuredProfile,
                                   [System.Text.Encoding]::ASCII)

    foreach ($case in $cases) {
        $caseRoot = Join-Path $runRoot "$($case.Name)-fast-$fastMemory"
        $passed = $false
        $failure = $null

        try {
            & $invokeInstalled `
                -InstalledSystemDirectory $InstalledSystemDirectory `
                -ProgramBinary $case.Binary `
                -ProgramName $case.ProgramName `
                -KickstartRom $KickstartRom `
                -RunRoot $caseRoot `
                -XdfTool $xdfTool `
                -StripTool $stripTool `
                -WinUAESourceLinux $WinUAESourceLinux `
                -WinUAEBuildLinux $WinUAEBuildLinux `
                -ExpectedResult $case.Expected `
                -ExpectedKickstartVersion $ExpectedKickstartVersion `
                -GuestArguments $case.Arguments `
                -ProfileTemplate $profilePath `
                -ExpectedInstalledRelease $ExpectedInstalledRelease `
                -CaptureMemory `
                -GdbPort $GdbPort `
                -TimeoutSeconds $TimeoutSeconds | Out-Host
            $passed = $true
        }
        catch {
            $failure = $_.Exception.Message
            Write-Warning "$($case.Name) with $fastMemory MiB fast memory failed: $failure"
        }

        $latestRun = $null
        if (Test-Path -LiteralPath $caseRoot -PathType Container) {
            $latestRun = Get-ChildItem -LiteralPath $caseRoot -Directory |
                Sort-Object LastWriteTime -Descending |
                Select-Object -First 1
        }
        $results = if ($latestRun) { Join-Path $latestRun.FullName 'results' } else { $null }

        $summary += [ordered]@{
            Program = $case.Name
            FastMemoryMiB = $fastMemory
            Passed = $passed
            BootInfo = if ($results) { Read-OptionalResult (Join-Path $results 'BootInfo') } else { $null }
            MemoryBefore = if ($results) { Read-OptionalResult (Join-Path $results 'MemoryBefore') } else { $null }
            MemoryAfter = if ($results) { Read-OptionalResult (Join-Path $results 'MemoryAfter') } else { $null }
            Failure = $failure
            RunDirectory = if ($latestRun) { $latestRun.FullName } else { $null }
        }
        $summary | ConvertTo-Json -Depth 4 |
            Set-Content -LiteralPath (Join-Path $runRoot 'summary.json')
    }
}

Write-Output "Memory matrix: $(Join-Path $runRoot 'summary.json')"
