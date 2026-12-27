param(
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$WinUAESourceLinux,

    [Parameter(Mandatory = $true)]
    [string]$WinUAEBuildLinux,

    [string[]]$Only,

    [string]$RunRoot,

    [string]$ProgramMediaDirectory,

    [switch]$DirectLaunch = $true,

    [string]$InstalledSystemDirectory,

    [string]$KickstartRom,

    [string]$ExpectedInstalledRelease = 'Release 3.2',

    [string]$ExpectedKickstartVersion = '47.96',

    [ValidateSet('null-video', 'dummy-audio')]
    [string]$EmulatorVariant = 'null-video',

    [ValidateRange(1, 65535)]
    [int]$GdbPort = 32347
)

$ErrorActionPreference = 'Stop'
if (-not $ProgramMediaDirectory) {
    $ProgramMediaDirectory = Join-Path $PSScriptRoot '..\media\current'
}
$invokeInstalledAdf = Join-Path $PSScriptRoot 'invoke-installed-adf.ps1'
if (-not $RunRoot) {
    $RunRoot = Join-Path ([System.IO.Path]::GetTempPath()) 'cm3-amiga-runs\installed-wb32-adf'
}

$cases = @(
    @{
        Name = 'minimal'
        Adf = 'cm3-minimal-runtime-control-v1-df1.adf'
        Program = 'amiga-minimal-hello'
        Expected = @('CM3 Amiga minimal hello passed')
    },
    @{
        Name = 'exec-memory'
        Adf = 'cm3-exec-memory-v1-wb204-df1.adf'
        Program = 'amiga-exec-memory-control'
        Expected = @('CM3 Exec memory query v1 passed')
    },
    @{
        Name = 'dos-rename'
        Adf = 'cm3-dos-rename-control-v1-df1.adf'
        Program = 'amiga-dos-rename-control'
        Expected = @('CM3 DOS rename control v1 passed')
    },
    @{
        Name = 'file-time'
        Adf = 'cm3-file-time-control-v1-df1.adf'
        Program = 'amiga-file-time-control'
        Expected = @('CM3 file timestamp control v1 passed')
    },
    @{
        Name = 'math-double'
        Adf = 'cm3-math-double-v1-wb204-df1.adf'
        Program = 'amiga-math-double-smoke'
        Expected = @('CM3 IEEE double math v1 passed')
    },
    @{
        Name = 'audio-channel'
        Adf = 'cm3-audio-channel-v1-wb204-df1.adf'
        Program = 'amiga-audio-channel-control'
        Expected = @('CM3 audio channel control v1 passed')
    },
    @{
        Name = 'audio-playback'
        Adf = 'cm3-audio-playback-v1-wb204-df1.adf'
        Program = 'amiga-audio-playback-smoke'
        Expected = @('CM3 audio playback v1 passed')
        RequiresAudio = $true
    },
    @{
        Name = 'libm3-stdio'
        Adf = 'cm3-libm3-stdio-v1-wb204-df1.adf'
        Program = 'CM3Stdio'
        Expected = @('CM3 libm3 stdio v1 stdout passed', 'CM3 libm3 stdio v1 stderr passed', 'CM3 libm3 stdio v1 passed')
    },
    @{
        Name = 'libm3-stdin'
        Adf = 'cm3-libm3-stdin-v1-wb204-df1.adf'
        Program = 'CM3Stdio'
        Input = 'A'
        GuestCommand = 'DF1:CM3Stdio'
        Expected = @('CM3 libm3 stdin v1 read A passed')
        ExpectedShellReturnCode = 0
    },
    @{
        Name = 'libm3-handle-status'
        Adf = 'cm3-libm3-handle-status-v36-df1-20261220.adf'
        Program = 'amiga-libm3-file-smoke'
        ProgramArguments = 'cm3-alpha "two words" @M3cm3probe=ok'
        Expected = @('CM3 read handle status passed', 'CM3 write handle status passed', 'CM3 libm3 file passed')
    },
    @{
        Name = 'libm3-close-status'
        Adf = 'cm3-libm3-close-status-v1-df1.adf'
        Program = 'amiga-libm3-file-smoke'
        ProgramArguments = 'cm3-alpha "two words" @M3cm3probe=ok'
        Expected = @('CM3 read handle status passed', 'CM3 write handle status passed', 'CM3 libm3 file passed')
    },
    @{
        Name = 'libm3-exit-flush'
        Adf = 'cm3-libm3-exit-flush-v1-wb204-df1.adf'
        Program = 'CM3ExitFlush'
        Expected = @('CM3 libm3 exit flush v1 buffered output passed')
    },
    @{
        Name = 'unsupported-process'
        Adf = 'cm3-unsupported-process-v1-wb204-df1.adf'
        Program = 'CM3Unsupported'
        Expected = @('CM3 unsupported process v1 Process.Create passed', 'CM3 unsupported process v1 Pipe.Open passed', 'CM3 unsupported process v1 passed')
    },
    @{
        Name = 'process-exit-status'
        Adf = 'cm3-process-exit-status-v3-diagnostic-wb204-df1.adf'
        Program = 'CM3ExitStatus'
        Expected = @('CM3 process exit status v1 requesting exit code 10', 'CM3 exit status v3 ERROR condition true')
        ExpectedFragments = @('Shell RC is 10')
    },
    @{
        Name = 'intuition-close'
        Adf = 'cm3-intuition-close-v1-df1.adf'
        Expected = @('CM3 Intuition close event passed')
        Interactive = $true
    },
    @{
        Name = 'graphics-open'
        Adf = 'cm3-graphics-open-control-v1-df1.adf'
        Expected = @('CM3 graphics open control passed')
        Interactive = $true
    },
    @{
        Name = 'graphics-text'
        Adf = 'cm3-graphics-text-v1-df1.adf'
        Expected = @('CM3 graphics window passed')
        Interactive = $true
    },
    @{
        Name = 'intuition-keyboard'
        Adf = 'cm3-intuition-keyboard-v1-wb204-df1.adf'
        Expected = @('CM3 keyboard test v1 passed')
        Interactive = $true
    },
    @{
        Name = 'intuition-mouse'
        Adf = 'cm3-intuition-mouse-v1-wb204-df1.adf'
        Expected = @('CM3 Intuition mouse event v1 passed')
        Interactive = $true
    },
    @{
        Name = 'workbench-launch-shell'
        Adf = 'cm3-workbench-launch-v1-wb204-df1.adf'
        Expected = @('CM3 Workbench launch v1 Shell control passed')
        Interactive = $true
    }
)

if (-not $KickstartRom -or -not $InstalledSystemDirectory) {
    throw 'Provide both an installed Workbench directory and its Kickstart ROM'
}
foreach ($required in @($KickstartRom, $invokeInstalledAdf)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}
if (-not (Test-Path -LiteralPath $InstalledSystemDirectory -PathType Container)) {
    throw "The installed Workbench drive is missing: $InstalledSystemDirectory"
}

$selected = @($cases | Where-Object {
    if ($Only) {
        $Only -contains $_.Name
    }
    else {
        -not $_.Interactive -and (-not $_.RequiresAudio -or $EmulatorVariant -eq 'dummy-audio')
    }
})
if ($selected.Count -eq 0) {
    throw 'No tests matched the requested names'
}
if (-not $Only -and $EmulatorVariant -eq 'null-video') {
    Write-Output 'SKIP audio-playback: the dummy-audio emulator variant was not selected'
}

$results = @()
foreach ($case in $selected) {
    $adf = Join-Path $ProgramMediaDirectory $case.Adf
    if (-not (Test-Path -LiteralPath $adf -PathType Leaf)) {
        throw "The program ADF is missing: $adf"
    }

    if ($case.RequiresAudio -and $EmulatorVariant -ne 'dummy-audio') {
        throw 'Audio playback requires the dummy-audio emulator variant'
    }
    Write-Output "Testing $($case.Name) on installed $ExpectedInstalledRelease"
    $expectedLines = $case.Expected
    $expectedFragments = $case.ExpectedFragments
    $expectedShellReturnCode = $case.ExpectedShellReturnCode
    $guestCommand = $case.GuestCommand
    if ($DirectLaunch -and -not $case.Interactive) {
        if (-not $case.Program) {
            throw "The test has no direct launch command: $($case.Name)"
        }
        $guestCommand = "DF1:$($case.Program)"
        if ($case.ProgramArguments) {
            $guestCommand += " $($case.ProgramArguments)"
        }
        if ($case.Name -eq 'process-exit-status') {
            $expectedLines = @('CM3 process exit status v1 requesting exit code 10')
            $expectedFragments = @()
            $expectedShellReturnCode = 10
        }
    }
    try {
        & $invokeInstalledAdf `
            -InstalledSystemDirectory $InstalledSystemDirectory `
            -ProgramAdf $adf `
            -KickstartRom $KickstartRom `
            -RunRoot $RunRoot `
            -WinUAESourceLinux $WinUAESourceLinux `
            -WinUAEBuildLinux $WinUAEBuildLinux `
            -ExpectedInstalledRelease $ExpectedInstalledRelease `
            -ExpectedKickstartVersion $ExpectedKickstartVersion `
            -EmulatorVariant $EmulatorVariant `
            -GdbPort $GdbPort `
            -ExpectedLines $expectedLines `
            -ExpectedFragments $expectedFragments `
            -InputText $case.Input `
            -GuestCommand $guestCommand `
            -ExpectedShellReturnCode $expectedShellReturnCode
        $results += [pscustomobject]@{ Test = $case.Name; Result = 'PASS' }
    }
    catch {
        $results += [pscustomobject]@{ Test = $case.Name; Result = 'FAIL' }
        Write-Warning "$($case.Name): $($_.Exception.Message)"
    }
}

$results | Format-Table -AutoSize
if ($results.Result -contains 'FAIL') {
    throw "The installed $ExpectedInstalledRelease ADF matrix has a failing test"
}
