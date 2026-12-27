param(
    [ValidateSet('current', 'archive', 'all')]
    [string]$Role = 'current',

    [string]$Group,

    [string]$Name = '*',

    [string]$ArchiveRoot = $env:CM3_AMIGA_ARCHIVE_ROOT,

    [switch]$AsPath,

    [switch]$VerifyHash
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw |
    ConvertFrom-Json

$selected = @($manifest.Images | Where-Object {
    ($Role -eq 'all' -or $_.Role -eq $Role) -and
    (-not $Group -or $_.Group -eq $Group) -and
    $_.Name -like $Name
})

foreach ($entry in $selected) {
    $path = Join-Path $repositoryRoot $entry.Path
    if ($entry.Role -eq 'archive' -and $ArchiveRoot) {
        $archivePrefix = 'scripts/amigaos-smoke/media/'
        if (-not $entry.Path.StartsWith($archivePrefix, [StringComparison]::Ordinal)) {
            throw "Unexpected archive path: $($entry.Path)"
        }
        $archiveRelative = $entry.Path.Substring($archivePrefix.Length)
        $path = Join-Path $ArchiveRoot $archiveRelative
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        if ($entry.Role -eq 'archive' -and -not $ArchiveRoot) {
            throw 'Archive ADFs are stored separately. Set CM3_AMIGA_ARCHIVE_ROOT or pass -ArchiveRoot.'
        }
        throw "The manifest image is missing: $($entry.Path)"
    }
    if ($VerifyHash -or $entry.Role -eq 'archive') {
        $actualHash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        if ($actualHash -cne $entry.SHA256) {
            throw "The manifest hash does not match: $($entry.Path)"
        }
    }

    if ($AsPath) {
        Write-Output $path
    }
    else {
        [pscustomobject]@{
            Name = $entry.Name
            Role = $entry.Role
            Group = $entry.Group
            Path = $entry.Path
            SHA256 = $entry.SHA256
        }
    }
}
