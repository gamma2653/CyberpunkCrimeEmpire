<#
.SYNOPSIS
    Offline compile check of the mod's redscript against the real game script bundle.

.DESCRIPTION
    Builds a throwaway game layout under $env:TEMP with the vanilla final.redscripts,
    the dependency mods' scripts and this repo's mod\r6\scripts, then runs the
    redscript compiler (scc.exe) on it. Prints errors and warnings from the log.
    Exit code 0 when it compiles, 1 on any error, timeout or nonzero exit.

    -Without leaves dependencies out by their Dest name, to compile the
    @if(!ModuleExists(...)) paths. Browser Extension needs Mod Settings, so leave
    those two out together; so does Audioware with Codeware.

    -Extra adds a folder of scripts from anywhere, for an optional dependency that is
    not installed here, such as Phone Extension Framework.

    This cannot run in CI: it needs the game's copyrighted script bundle.

.EXAMPLE
    pwsh tools/check-redscript.ps1
    pwsh tools/check-redscript.ps1 -KeepTemp
    pwsh tools/check-redscript.ps1 -Without Codeware,Audioware
    pwsh tools/check-redscript.ps1 -Without BrowserExtension,ModSettings
    pwsh tools/check-redscript.ps1 -Extra C:\temp\PhoneExtension
#>
[CmdletBinding()]
param(
    [string]$GameDir = 'E:\Steam\steamapps\common\Cyberpunk 2077',
    [string]$ModsDir = 'E:\Modlists\PROJECT2077\mods',
    [string]$Scc = 'E:\Modlists\PROJECT2077\mods\redscript\engine\tools\scc.exe',
    [int]$TimeoutSeconds = 120,
    [string[]]$Without = @(),
    [string]$Extra = '',
    [switch]$KeepTemp
)

$ErrorActionPreference = 'Stop'

# Dependency scripts copied into game\r6\scripts before ours. Add entries here.
#   Source: path relative to $ModsDir (a folder or a wildcard of files)
#   Dest:   subfolder of game\r6\scripts to copy into
$Dependencies = @(
    @{ Source = 'Browser Extension\r6\scripts\BrowserExtension';                 Dest = 'BrowserExtension' }
    @{ Source = 'Mod Settings - 2.51 update\red4ext\plugins\mod_settings\*.reds'; Dest = 'ModSettings' }
    @{ Source = 'Codeware - 2.51 update\red4ext\plugins\Codeware\Scripts\*.reds'; Dest = 'Codeware' }
    @{ Source = 'Audioware - 2.51 update\r6\scripts\Audioware';                  Dest = 'Audioware' }
)

# pwsh -File hands "a,b" over as one string.
$Without = @($Without | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
foreach ($name in $Without) {
    if ($name -notin $Dependencies.Dest) { Write-Error "Unknown dependency: $name (known: $($Dependencies.Dest -join ', '))"; exit 1 }
}
$Dependencies = @($Dependencies | Where-Object { $_.Dest -notin $Without })
if ($Without.Count) { Write-Host "Left out: $($Without -join ', ')" }

$repoRoot = Split-Path -Parent $PSScriptRoot
$modScripts = Join-Path $repoRoot 'mod\r6\scripts'
$bundle = Join-Path $GameDir 'r6\cache\final.redscripts'

foreach ($p in @($bundle, $Scc)) {
    if (-not (Test-Path -LiteralPath $p)) { Write-Error "Not found: $p"; exit 1 }
}

$layout = Join-Path $env:TEMP ("crimeempire-scc-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
$scriptsDir = Join-Path $layout 'game\r6\scripts'
$cacheDir = Join-Path $layout 'game\r6\cache'
$logFile = Join-Path $layout 'game\r6\logs\redscript_rCURRENT.log'
$failed = $false

try {
    New-Item -ItemType Directory -Force -Path $scriptsDir, $cacheDir | Out-Null
    Copy-Item -LiteralPath $bundle -Destination $cacheDir

    foreach ($dep in $Dependencies) {
        $src = Join-Path $ModsDir $dep.Source
        $dest = Join-Path $scriptsDir $dep.Dest
        if (-not (Test-Path -Path $src)) { Write-Error "Dependency not found: $src"; exit 1 }
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        if (Test-Path -Path $src -PathType Container) {
            Copy-Item -Path (Join-Path $src '*') -Destination $dest -Recurse -Force
        } else {
            Copy-Item -Path $src -Destination $dest -Force
        }
    }

    if ($Extra) {
        if (-not (Test-Path -LiteralPath $Extra -PathType Container)) { Write-Error "Not a folder: $Extra"; exit 1 }
        if (-not (Get-ChildItem -LiteralPath $Extra -Recurse -Filter '*.reds' -File)) { Write-Error "No .reds files in $Extra"; exit 1 }
        $dest = Join-Path $scriptsDir 'Extra'
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        Copy-Item -Path (Join-Path $Extra '*') -Destination $dest -Recurse -Force
        Write-Host "Added: $Extra"
    }

    $ours = @(Get-ChildItem -LiteralPath $modScripts -Recurse -Filter '*.reds' -File)
    if (-not $ours.Count) { Write-Error "No .reds files in $modScripts"; exit 1 }
    Copy-Item -Path (Join-Path $modScripts '*') -Destination $scriptsDir -Recurse -Force
    Write-Host ("Compiling {0} mod .reds file(s) with {1} dependency set(s)" -f $ours.Count, $Dependencies.Count)

    $stdout = Join-Path $layout 'scc.stdout.txt'
    $stderr = Join-Path $layout 'scc.stderr.txt'
    $proc = Start-Process -FilePath $Scc -ArgumentList @('-compile', "`"$scriptsDir`"") `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr -NoNewWindow -PassThru

    # On a compile error scc logs it at once, then waits on a message box ("OK"). Once an
    # error is in the log and the log has stopped growing, close our scc.
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $size = -1
    $quiet = 0
    $stoppedOnError = $false
    while (-not $proc.WaitForExit(500) -and (Get-Date) -lt $deadline) {
        $now = (Get-Item -LiteralPath $stdout -ErrorAction SilentlyContinue).Length
        if ($now -eq $size) { $quiet++ } else { $quiet = 0; $size = $now }
        if ($quiet -ge 1 -and (Select-String -LiteralPath $stdout -Pattern '^\[ERROR' -Quiet)) {
            try { $proc.Kill($true) } catch { }
            $proc.WaitForExit()
            $stoppedOnError = $true
            break
        }
    }

    if ($stoppedOnError) {
        $failed = $true
    } elseif (-not $proc.HasExited) {
        try { $proc.Kill($true) } catch { }
        Write-Host "TIMEOUT: scc did not finish within $TimeoutSeconds s (killed)" -ForegroundColor Red
        $failed = $true
    } elseif ($proc.ExitCode -ne 0) {
        Write-Host "scc exited with code $($proc.ExitCode)" -ForegroundColor Red
        $failed = $true
    }

    foreach ($f in @($stdout, $stderr)) {
        if ((Test-Path $f) -and (Get-Item $f).Length -gt 0) {
            $text = (Get-Content -Raw $f).Trim()
            if ($text) { Write-Host "--- $(Split-Path -Leaf $f)"; Write-Host $text }
        }
    }

    if (Test-Path -LiteralPath $logFile) {
        $lines = @(Get-Content -LiteralPath $logFile)
        $hasError = $false
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '\[(ERROR|WARN)') {
                if ($Matches[1] -eq 'ERROR') { $hasError = $true }
                Write-Host $lines[$i] -ForegroundColor ($(if ($Matches[1] -eq 'ERROR') { 'Red' } else { 'Yellow' }))
                # Error details span the following lines until the next log entry.
                $j = $i + 1
                while ($j -lt $lines.Count -and $lines[$j] -notmatch '^\[') {
                    Write-Host $lines[$j]
                    $j++
                }
                $i = $j - 1
            }
        }
        if ($hasError) { $failed = $true }
    } else {
        Write-Host "No compiler log at $logFile" -ForegroundColor Red
        $failed = $true
    }
}
finally {
    if ($KeepTemp) {
        Write-Host "Kept temp layout: $layout"
    } else {
        Remove-Item -LiteralPath $layout -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if ($failed) { Write-Host 'redscript FAILED' -ForegroundColor Red; exit 1 }
Write-Host 'redscript OK' -ForegroundColor Green
exit 0
