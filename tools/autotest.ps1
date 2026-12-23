<#
.SYNOPSIS
    Play Crime Empire's in-game test by itself and collect the results.

.DESCRIPTION
    -Setup makes the pieces, once: an MO2 profile "Crime Empire Test" (a copy of the
    normal profile, with its own saves), one save in it copied from a real manual save,
    and a small mod "Crime Empire Test Runner" holding autotest.json, enabled only there.

    Without -Setup it launches the game through MO2 on that profile. The mod loads the
    test save by name, blocks all saving, runs the tests and quits. MO2 lays a profile's
    saves over the real ones instead of hiding them, so the real saves are also copied to
    a backup first and compared afterwards.

    Refuses to run while the game or MO2 is open. Never touches a program it did not start.

.EXAMPLE
    pwsh tools/autotest.ps1 -Setup -FromSave ManualSave-12
    pwsh tools/autotest.ps1
    pwsh tools/autotest.ps1 -Tests guards,attack1
#>
[CmdletBinding()]
param(
    [switch]$Setup,
    [string]$FromSave,
    [string[]]$Tests = @('selftest', 'despawn', 'guards', 'attack1', 'attack2', 'attack3', 'job0', 'job1', 'job2', 'job3', 'war', 'spots', 'features'),
    [int]$MaxSeconds = 1200,
    [string]$Instance = 'E:\Modlists\PROJECT2077',
    [string]$BaseProfile = 'Default Modified',
    [string]$Saves = (Join-Path $env:USERPROFILE 'Saved Games\CD Projekt Red\Cyberpunk 2077'),
    [string]$BackupRoot = 'D:\Backups\Modding'
)

$ErrorActionPreference = 'Stop'
$testProfile = 'Crime Empire Test'
$runnerMod = 'Crime Empire Test Runner'
$testSave = 'ManualSave-900'
$cet = 'bin\x64\plugins\cyber_engine_tweaks\mods\CrimeEmpire'

$profiles = Join-Path $Instance 'profiles'
$baseDir = Join-Path $profiles $BaseProfile
$testDir = Join-Path $profiles $testProfile
$runnerDir = Join-Path $Instance "mods\$runnerMod"
$mo2Ini = Join-Path $Instance 'ModOrganizer.ini'

function Stop-WithMessage([string]$Text) { Write-Host $Text -ForegroundColor Red; exit 1 }

function Get-SaveState {
    $state = @{}
    # user.gls is the login session, not a save; the game renews it at every launch.
    foreach ($f in Get-ChildItem -LiteralPath $Saves -Recurse -File | Where-Object { $_.Name -ne 'user.gls' }) {
        $state[$f.FullName.Substring($Saves.Length + 1)] = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    }
    $state
}

# The test profile follows the normal one, with the runner on top.
function Update-TestModList {
    $lines = @(Get-Content -LiteralPath (Join-Path $baseDir 'modlist.txt') | Where-Object { $_ -notmatch "^[+-]$([regex]::Escape($runnerMod))$" })
    $head = @($lines | Where-Object { $_ -like '#*' })
    $rest = @($lines | Where-Object { $_ -notlike '#*' })
    Set-Content -LiteralPath (Join-Path $testDir 'modlist.txt') -Value ($head + "+$runnerMod" + $rest)
}

if (Get-Process -Name 'Cyberpunk2077', 'ModOrganizer' -ErrorAction SilentlyContinue) {
    Stop-WithMessage 'Close the game and Mod Organizer first.'
}
foreach ($p in $Instance, $baseDir, $Saves) {
    if (-not (Test-Path -LiteralPath $p)) { Stop-WithMessage "Not found: $p" }
}

# ---- setup -------------------------------------------------------------------

if ($Setup) {
    if (-not $FromSave) { Stop-WithMessage 'Say which save to copy, e.g. -FromSave ManualSave-12' }
    $from = Join-Path $Saves $FromSave
    if (-not (Test-Path -LiteralPath (Join-Path $from 'sav.dat'))) { Stop-WithMessage "No such save: $from" }
    if (Test-Path -LiteralPath (Join-Path $Saves $testSave)) { Stop-WithMessage "$testSave exists among the real saves; pick another name in this script." }

    if (-not (Test-Path -LiteralPath $testDir)) {
        New-Item -ItemType Directory -Path $testDir | Out-Null
        Get-ChildItem -LiteralPath $baseDir -File | Where-Object { $_.Name -notlike '*.bak' } | Copy-Item -Destination $testDir
    }
    $settings = Join-Path $testDir 'settings.ini'
    $text = Get-Content -Raw -LiteralPath $settings
    if ($text -notmatch '(?m)^LocalSaves=') { Stop-WithMessage "No LocalSaves line in $settings" }
    Set-Content -LiteralPath $settings -Value ($text -replace '(?m)^LocalSaves=\w+', 'LocalSaves=true') -NoNewline

    $to = Join-Path $testDir "saves\$testSave"
    New-Item -ItemType Directory -Force -Path $to | Out-Null
    Get-ChildItem -LiteralPath $from -File | Copy-Item -Destination $to -Force
    # The save's own name for itself has to match its folder.
    $meta = Join-Path $to 'metadata.9.json'
    $json = Get-Content -Raw -LiteralPath $meta
    Set-Content -LiteralPath $meta -Value ($json -replace ('"' + [regex]::Escape($FromSave) + '"'), "`"$testSave`"") -NoNewline

    New-Item -ItemType Directory -Force -Path (Join-Path $runnerDir $cet) | Out-Null
    Set-Content -LiteralPath (Join-Path $runnerDir 'meta.ini') -Value "[General]`r`ncomments=Turns on Crime Empire's automated test. Enable only in the profile `"$testProfile`"."
    Update-TestModList
    Write-Host "Ready: profile `"$testProfile`" with $testSave (a copy of $FromSave)." -ForegroundColor Green
    exit 0
}

# ---- run -----------------------------------------------------------------------

if (-not (Test-Path -LiteralPath (Join-Path $testDir "saves\$testSave\sav.dat"))) { Stop-WithMessage 'Run it with -Setup first.' }
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
$out = Join-Path (Split-Path -Parent $PSScriptRoot) "test-results\$stamp"
New-Item -ItemType Directory -Force -Path $out | Out-Null

$backup = Join-Path $BackupRoot "$(Get-Date -Format 'yyyy-MM-dd')\Cyberpunk saves before autotest $stamp"
New-Item -ItemType Directory -Force -Path $backup | Out-Null
Copy-Item -Path (Join-Path $Saves '*') -Destination $backup -Recurse -Force
$before = Get-SaveState
foreach ($k in $before.Keys) {
    if ((Get-FileHash -LiteralPath (Join-Path $backup $k) -Algorithm SHA256).Hash -ne $before[$k]) { Stop-WithMessage "The save backup does not match: $k" }
}
Write-Host "Saves backed up to $backup ($($before.Count) files)"

Update-TestModList
$config = @{ save = $testSave; tests = ($Tests -join ','); maxSeconds = $MaxSeconds }
Set-Content -LiteralPath (Join-Path $runnerDir "$cet\autotest.json") -Value ($config | ConvertTo-Json)

# Files the mod writes can land in any of these.
$places = @("$Instance\overwrite", "$Instance\overwrite\Root", $runnerDir, "$Instance\mods\Crime Empire (dev)") | ForEach-Object { Join-Path $_ $cet }
function Find-Written([string]$Name) {
    foreach ($p in $places) {
        $f = Join-Path $p $Name
        if (Test-Path -LiteralPath $f) { return $f }
    }
}
foreach ($name in 'autotest-result.txt', 'autotest-shot.txt') {
    while ($old = Find-Written $name) { Remove-Item -LiteralPath $old }
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace CE -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
'@
function Test-GameInFront([int]$GameId) {
    [uint32]$front = 0
    [void][CE.Win]::GetWindowThreadProcessId([CE.Win]::GetForegroundWindow(), [ref]$front)
    $front -eq $GameId
}
# The loading screen waits for a key. Only ever pressed with the game in front.
function Send-Space([int]$GameId) {
    if (-not (Test-GameInFront $GameId)) { return }
    [CE.Win]::keybd_event(0x20, 0x39, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [CE.Win]::keybd_event(0x20, 0x39, 2, [UIntPtr]::Zero)
}
function Save-Screen([string]$Name, [int]$GameId) {
    # Only when the game is in front, so nothing else on the desktop is captured.
    if (-not (Test-GameInFront $GameId)) { Write-Host "  no picture of ${Name}: the game is not in front" -ForegroundColor Yellow; return }
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = [System.Drawing.Bitmap]::new($b.Width, $b.Height)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
        $bmp.Save((Join-Path $out "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Host "  picture: $Name"
    } finally { $g.Dispose(); $bmp.Dispose() }
}

$iniBefore = Get-Content -LiteralPath $mo2Ini | Where-Object { $_ -like 'selected_profile=*' }
$launched = Get-Date
$mo2 = Start-Process -FilePath (Join-Path $Instance 'ModOrganizer.exe') -WorkingDirectory $Instance -PassThru `
    -ArgumentList '-p', "`"$testProfile`"", 'run', '-e', '"Cyberpunk 2077"'
$game = $null
$timedOut = $false
try {
    $deadline = $launched.AddSeconds(240)
    while (-not $game -and (Get-Date) -lt $deadline -and -not $mo2.HasExited) {
        Start-Sleep -Milliseconds 1000
        $game = Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue | Where-Object { $_.StartTime -ge $launched } | Select-Object -First 1
    }
    if ($game) {
        Write-Host "Game running (process $($game.Id))"
        $deadline = (Get-Date).AddSeconds($MaxSeconds + 180)
        $shown = 0
        $lines = @()
        $nextKey = Get-Date
        while (-not $game.HasExited) {
            Start-Sleep -Milliseconds 400
            if ($shot = Find-Written 'autotest-shot.txt') {
                $name = (Get-Content -LiteralPath $shot -TotalCount 1) -replace '[^\w-]', ''
                Remove-Item -LiteralPath $shot
                if ($name) { Save-Screen $name $game.Id }
            }
            if ($file = Find-Written 'autotest-result.txt') {
                $lines = @(Get-Content -LiteralPath $file)
                for (; $shown -lt $lines.Count; $shown++) { Write-Host $lines[$shown] }
            }
            if (($lines -match 'loading ') -and -not ($lines -match 'test: ') -and (Get-Date) -ge $nextKey) {
                Send-Space $game.Id
                $nextKey = (Get-Date).AddSeconds(4)
            }
            if ((Get-Date) -gt $deadline) {
                Write-Host 'The game did not quit in time; closing it.' -ForegroundColor Red
                $timedOut = $true
                Stop-Process -Id $game.Id -Force
                break
            }
        }
    }
    # MO2 cleans up its root files after the game, then closes. Never cut that short.
    if (-not $mo2.WaitForExit(120000)) { Write-Host 'Mod Organizer is still open. Close it yourself once it is done.' -ForegroundColor Yellow }
} finally {
    Remove-Item -LiteralPath (Join-Path $runnerDir "$cet\autotest.json") -ErrorAction SilentlyContinue
    if ($mo2.HasExited -and $iniBefore) {
        # Put the normal profile back as the selected one.
        $ini = Get-Content -LiteralPath $mo2Ini | ForEach-Object { if ($_ -like 'selected_profile=*') { $iniBefore } else { $_ } }
        Set-Content -LiteralPath $mo2Ini -Value $ini
    }
}

# ---- results -------------------------------------------------------------------

$file = Find-Written 'autotest-result.txt'
$lines = @()
if ($file) {
    $lines = @(Get-Content -LiteralPath $file)
    Move-Item -LiteralPath $file -Destination (Join-Path $out 'result.txt')
}
foreach ($log in "$Instance\overwrite\Root\bin\x64\plugins\cyber_engine_tweaks\scripting.log", "$Instance\overwrite\r6\logs\redscript_rCURRENT.log") {
    if (Test-Path -LiteralPath $log) { Copy-Item -LiteralPath $log -Destination $out }
}

$after = Get-SaveState
$changed = @(@($before.Keys) + @($after.Keys) | Sort-Object -Unique | Where-Object { $before[$_] -ne $after[$_] })
$crash = @(Get-ChildItem -LiteralPath (Join-Path $env:LOCALAPPDATA 'REDEngine\ReportQueue') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.CreationTime -ge $launched })
$passed = @($lines | Where-Object { $_ -like 'PASS*' }).Count
$failed = @($lines | Where-Object { $_ -like 'FAIL*' })
$done = $lines -contains 'DONE'

Write-Host ''
Write-Host "$passed passed, $($failed.Count) failed$(if (-not $done) { ', and the run did not finish' })"
$failed | ForEach-Object { Write-Host $_ -ForegroundColor Red }
if ($crash.Count) { Write-Host "Crash report: $($crash[0].FullName)" -ForegroundColor Red }
if ($changed.Count) {
    Write-Host "REAL SAVES CHANGED (backup: $backup):" -ForegroundColor Red
    $changed | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
} else {
    Write-Host 'Real saves unchanged.' -ForegroundColor Green
}
Write-Host "Results: $out"
if ($done -and -not $failed.Count -and -not $crash.Count -and -not $changed.Count -and -not $timedOut) { exit 0 }
exit 1
