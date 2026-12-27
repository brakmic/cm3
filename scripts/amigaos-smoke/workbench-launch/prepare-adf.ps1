param(
    [Parameter(Mandatory = $true)]
    [string]$XdfTool,

    [Parameter(Mandatory = $true)]
    [string]$StripTool,

    [Parameter(Mandatory = $true)]
    [string]$IconTool,

    [Parameter(Mandatory = $true)]
    [string]$Executable,

    [string]$DiskIconTemplate,

    [string]$ToolIconTemplate = (Join-Path $PSScriptRoot '..\media\icons\cm3-tool.info'),

    [Parameter(Mandatory = $true)]
    [string]$OutputPath,

    [string]$ToolType,

    [switch]$IncludeProject
)

$ErrorActionPreference = 'Stop'

foreach ($required in @(
    $XdfTool, $StripTool, $IconTool, $Executable,
    $ToolIconTemplate
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required file is missing: $required"
    }
}
if ($DiskIconTemplate -and
    -not (Test-Path -LiteralPath $DiskIconTemplate -PathType Leaf)) {
    throw "The disk icon template is missing: $DiskIconTemplate"
}

$image = [System.IO.Path]::GetFullPath($OutputPath)
if (Test-Path -LiteralPath $image) {
    throw "Choose a new ADF path so an existing disk is preserved: $image"
}

New-Item -ItemType Directory -Path (Split-Path $image -Parent) -Force |
    Out-Null

$tempName = [guid]::NewGuid().ToString('N')
$tempDirectory = Split-Path $image -Parent
$strippedExecutable = Join-Path $tempDirectory "$tempName-executable"
$toolIcon = Join-Path $tempDirectory "$tempName-tool.info"
$editedToolIcon = Join-Path $tempDirectory "$tempName-edited.info"
$projectIcon = Join-Path $tempDirectory "$tempName-project.info"
$projectData = Join-Path $tempDirectory "$tempName-project-data"
$launcher = Join-Path $tempDirectory "$tempName-launcher"

try {
    $launcherText = "Avail`nDF1:CM3IconTest`nAvail`n"
    [System.IO.File]::WriteAllText(
        $launcher,
        $launcherText,
        [System.Text.Encoding]::ASCII
    )

    Copy-Item -LiteralPath $Executable -Destination $strippedExecutable
    & $StripTool $strippedExecutable
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not strip the Workbench test executable'
    }

    Copy-Item -LiteralPath $ToolIconTemplate -Destination $toolIcon
    if ($ToolType) {
        & $IconTool --edit 'DiskObject:StackSize=32768' `
            --set $ToolType --pos '100,20' -o $editedToolIcon $toolIcon
    }
    else {
        & $IconTool --edit 'DiskObject:StackSize=32768' `
            --pos '100,20' -o $editedToolIcon $toolIcon
    }
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not prepare the Workbench tool icon'
    }

    $xdfArguments = @(
        $image, 'format', 'CM3IconTest', '+',
        'write', $strippedExecutable, 'CM3IconTest', '+',
        'write', $editedToolIcon, 'CM3IconTest.info'
    )

    if ($IncludeProject) {
        [System.IO.File]::WriteAllText(
            $projectData,
            "CM3 project test data`n",
            [System.Text.Encoding]::ASCII
        )
        & $IconTool --edit 'DiskObject:Type=4' `
            --edit 'DiskObject:StackSize=32768' `
            --set-default-tool 'CM3IconTest:CM3IconTest' `
            --pos '170,20' -o $projectIcon $toolIcon
        if ($LASTEXITCODE -ne 0) {
            throw 'Could not prepare the Workbench project icon'
        }

        $xdfArguments += @(
            '+', 'write', $projectData, 'CM3Project',
            '+', 'write', $projectIcon, 'CM3Project.info'
        )
    }
    if ($DiskIconTemplate) {
        $xdfArguments += @('+', 'write', $DiskIconTemplate, 'Disk.info')
    }
    $xdfArguments += @('+', 'write', $launcher, 'RunCM3', '+', 'info')
    & $XdfTool @xdfArguments
    if ($LASTEXITCODE -ne 0) {
        throw "Could not prepare the Workbench test ADF: $image"
    }

    Write-Output "CM3 Workbench test disk prepared: $image"
    Write-Output 'Double-click CM3IconTest in the disk window.'
    if ($IncludeProject) {
        Write-Output 'Double-click CM3Project to test its Default Tool.'
    }
    Write-Output 'For a Shell control, run: Execute DF1:RunCM3'
}
finally {
    $temporaryFiles = @(
        $strippedExecutable, $toolIcon, $editedToolIcon,
        $projectIcon, $projectData, $launcher
    )
    Remove-Item -LiteralPath $temporaryFiles -ErrorAction SilentlyContinue
}
