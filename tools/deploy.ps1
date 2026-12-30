<#
.SYNOPSIS
    Mirror the repo's mod\ folder into the MO2 mod folder.

.DESCRIPTION
    Refuses to run while Cyberpunk 2077 or Mod Organizer is open. Deletes everything
    in the destination except the preserved files (meta.ini and the mod's runtime
    data), then copies mod\ in. Touches nothing outside the destination folder.

    -Source and -Destination deploy another folder as another MO2 mod: the Shifting Wars add-on.

.EXAMPLE
    pwsh tools/deploy.ps1 -DryRun
    pwsh tools/deploy.ps1
    pwsh tools/deploy.ps1 -Source addons/ShiftingWars/mod -Destination 'E:\Modlists\PROJECT2077\mods\Shifting Wars (dev)'
#>
[CmdletBinding()]
param(
    [string]$Destination = 'E:\Modlists\PROJECT2077\mods\Crime Empire (dev)',
    [string]$Source = 'mod',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

# Paths relative to $Destination that are never deleted: MO2's metadata and
# files the mod writes at runtime (MO2 writes them into the mod folder when they
# already exist there).
$Preserve = @(
    'meta.ini'
    'bin\x64\plugins\cyber_engine_tweaks\mods\CrimeEmpire\terminals.json'
)

$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repoRoot $Source

$running = @(Get-Process -Name 'Cyberpunk2077', 'ModOrganizer' -ErrorAction SilentlyContinue)
if ($running.Count -gt 0) {
    $names = ($running | Select-Object -ExpandProperty ProcessName -Unique) -join ', '
    Write-Host "Refusing to deploy: close $names first." -ForegroundColor Red
    exit 1
}

if (-not (Test-Path -LiteralPath $source -PathType Container)) {
    Write-Host "Source not found: $source" -ForegroundColor Red
    exit 1
}

$destFull = [System.IO.Path]::GetFullPath($Destination).TrimEnd('\')
$prefix = $destFull + '\'
$preserveSet = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($p in $Preserve) { [void]$preserveSet.Add($p) }

$tag = if ($DryRun) { '[dry run] ' } else { '' }

# 1. Remove everything in the destination except preserved files.
if (Test-Path -LiteralPath $destFull) {
    $files = Get-ChildItem -LiteralPath $destFull -Recurse -File -Force
    foreach ($f in $files) {
        if (-not $f.FullName.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { continue }
        $rel = $f.FullName.Substring($prefix.Length)
        if ($preserveSet.Contains($rel)) { Write-Host "${tag}keep    $rel"; continue }
        Write-Host "${tag}remove  $rel"
        if (-not $DryRun) { Remove-Item -LiteralPath $f.FullName -Force }
    }
    if (-not $DryRun) {
        # Drop directories left empty, deepest first.
        Get-ChildItem -LiteralPath $destFull -Recurse -Directory -Force |
            Sort-Object { $_.FullName.Length } -Descending |
            Where-Object { $_.FullName.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -and
                           -not (Get-ChildItem -LiteralPath $_.FullName -Force) } |
            ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force }
    }
} else {
    Write-Host "${tag}create  $destFull"
    if (-not $DryRun) { New-Item -ItemType Directory -Path $destFull | Out-Null }
}

# 2. Copy mod\ in.
$srcFull = [System.IO.Path]::GetFullPath($source).TrimEnd('\') + '\'
$count = 0
foreach ($f in Get-ChildItem -LiteralPath $source -Recurse -File -Force) {
    $rel = $f.FullName.Substring($srcFull.Length)
    $target = Join-Path $destFull $rel
    Write-Host "${tag}copy    $rel"
    if (-not $DryRun) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath $f.FullName -Destination $target -Force
    }
    $count++
}

Write-Host "${tag}$count file(s) deployed to $destFull"
exit 0
