<#
.SYNOPSIS
    Zip the contents of mod\ into dist\CrimeEmpire-<version>.zip, or an add-on into its own.

.DESCRIPTION
    The zip root holds archive\, bin\ and r6\ (laid out like the game folder), so it can be
    installed with MO2 or extracted into the game folder. The version is the one in
    release.json unless another is given.

    -Source and -Name pack another folder under another name: the Shifting Wars add-on.

.EXAMPLE
    pwsh tools/package.ps1
    pwsh tools/package.ps1 -Source addons/ShiftingWars/mod -Name ShiftingWars
#>
[CmdletBinding()]
param(
    [string]$Version,
    [string]$Source = 'mod',
    [string]$Name = 'CrimeEmpire'
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $Version) { $Version = (Get-Content -Raw -LiteralPath (Join-Path $repoRoot 'release.json') | ConvertFrom-Json).version }
$source = Join-Path $repoRoot $Source
$dist = Join-Path $repoRoot 'dist'
$zip = Join-Path $dist "$Name-$Version.zip"

if (-not (Test-Path -LiteralPath $source -PathType Container)) {
    Write-Host "Source not found: $source" -ForegroundColor Red
    exit 1
}

New-Item -ItemType Directory -Force -Path $dist | Out-Null
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }

# Skip runtime files the mod writes next to itself.
$exclude = @('terminals.json', '*.log')

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$separator = [System.IO.Path]::DirectorySeparatorChar
$srcFull = [System.IO.Path]::GetFullPath($source).TrimEnd($separator) + $separator
$entries = 0
$archive = [System.IO.Compression.ZipFile]::Open($zip, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in Get-ChildItem -LiteralPath $source -Recurse -File -Force) {
        if ($exclude | Where-Object { $f.Name -like $_ }) { continue }
        $rel = $f.FullName.Substring($srcFull.Length).Replace('\', '/')
        # Somebody's own voice (tools/record.py) is private.
        if ($rel -like 'r6/audioware/CrimeEmpireTakes/*' -or $rel -like 'r6/audioware/CrimeEmpire/*/r/*') { continue }
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive, $f.FullName, $rel, [System.IO.Compression.CompressionLevel]::Optimal)
        $entries++
    }
    # The licence goes with the mod, beside its own files, and not into the game's folder itself.
    $licence = Join-Path $repoRoot 'LICENSE'
    if ($Name -eq 'CrimeEmpire' -and (Test-Path -LiteralPath $licence)) {
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive, $licence, 'bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire/LICENSE.txt', [System.IO.Compression.CompressionLevel]::Optimal)
        $entries++
    }
} finally { $archive.Dispose() }

Write-Host ("Wrote {0} ({1} entries, {2:N0} bytes)" -f $zip, $entries, (Get-Item $zip).Length)
exit 0
