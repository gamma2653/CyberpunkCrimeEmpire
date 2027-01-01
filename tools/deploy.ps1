<#
.SYNOPSIS
    Mirror the repo's mod\ folder into the MO2 mod folder.

.DESCRIPTION
    Refuses to run while Cyberpunk 2077 or Mod Organizer is open. Deletes everything
    in the destination except the preserved files (meta.ini and the mod's runtime
    data), then copies mod\ in. Touches nothing outside the destination folder.

    Refuses a destination that does not look like an earlier copy of the source: one with
    anything but the game's folders at its top, or with files of which none are the source's.
    Refuses one that is a link, or holds one: what is behind it is not the mod folder's.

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
    'bin\x64\plugins\cyber_engine_tweaks\mods\CrimeEmpire\terminals.json.bad'   # a damaged one, set aside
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

$destFull = [System.IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination))
$destRoot = [System.IO.Path]::GetPathRoot($destFull).TrimEnd('\')
$destFull = $destFull.TrimEnd('\')
# Without its backslash "E:" means the current folder on that drive, so the checks below would look elsewhere.
if ($destFull -eq $destRoot) {
    Write-Host "Refusing to deploy: $destFull is a whole drive." -ForegroundColor Red
    exit 1
}
$prefix = $destFull + '\'
$preserveSet = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($p in $Preserve) { [void]$preserveSet.Add($p) }

# What goes in. A preserved file is the destination's own and never comes from here.
$srcFull = [System.IO.Path]::GetFullPath($source).TrimEnd('\') + '\'
$new = @(Get-ChildItem -LiteralPath $srcFull -Recurse -File -Force |
    ForEach-Object { $_.FullName.Substring($srcFull.Length) } |
    Where-Object { -not $preserveSet.Contains($_) })
if (-not $new.Count) {
    Write-Host "Nothing to deploy in $source" -ForegroundColor Red
    exit 1
}

# Everything in the destination is about to be deleted: make sure it is the right folder.
if ($prefix.StartsWith($srcFull, [StringComparison]::OrdinalIgnoreCase) -or $srcFull.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host "Refusing to deploy: $destFull and the source $source overlap." -ForegroundColor Red
    exit 1
}
if (Test-Path -LiteralPath $destFull) {
    # A junction to the repo's own mod\ has another path, so the check above does not see it.
    $links = @(@(Get-Item -LiteralPath $destFull -Force) + @(Get-ChildItem -LiteralPath $destFull -Recurse -Directory -Force) |
        Where-Object { $_.LinkType })
    if ($links.Count) {
        Write-Host "Refusing to deploy: $($links[0].FullName) is a link to another folder." -ForegroundColor Red
        exit 1
    }
    $gameFolders = 'archive', 'bin', 'engine', 'r6', 'red4ext'
    $foreign = @(Get-ChildItem -LiteralPath $destFull -Force |
        Where-Object { $_.Name -ne 'meta.ini' -and (-not $_.PSIsContainer -or $_.Name -notin $gameFolders) })
    if ($foreign.Count) {
        Write-Host "Refusing to deploy: $destFull is not a folder of this mod, it holds $($foreign[0].Name)." -ForegroundColor Red
        exit 1
    }
    $old = @(Get-ChildItem -LiteralPath $destFull -Recurse -File -Force |
        Where-Object { -not $preserveSet.Contains($_.FullName.Substring($prefix.Length)) })
    $same = @($new | Where-Object { Test-Path -LiteralPath (Join-Path $destFull $_) })
    if ($old.Count -and -not $same.Count) {
        Write-Host "Refusing to deploy: $destFull holds another mod, none of its files are in $source. If it is the right folder, empty it yourself first." -ForegroundColor Red
        exit 1
    }
}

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
foreach ($rel in $new) {
    $target = Join-Path $destFull $rel
    Write-Host "${tag}copy    $rel"
    if (-not $DryRun) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath (Join-Path $srcFull $rel) -Destination $target -Force
    }
}

Write-Host "${tag}$($new.Count) file(s) deployed to $destFull"
exit 0
