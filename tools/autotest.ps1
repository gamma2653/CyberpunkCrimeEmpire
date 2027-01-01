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

    Every test has a name, feature.thing.kind, and some have tags. The kind is "rules"
    (the numbers; over at once) or "world" (played out in the street, about half a minute
    each). They are listed in the mod's own source, which this script reads.

    -Tests and -Skip take any whole words of a name or tag, separated by commas, and
    a+b for tests that match both: trouble, rules, fight, trouble.driveby, crew+world.

    -Playtest also builds each setup of docs/PLAYTEST.md after the tests and runs three
    days of it. Without -Tests it runs one short test before them.

    -TestSave picks another test save, for something that needs V further on in the
    story. Make it once with -Setup and the same -TestSave.

    Refuses to run while the game or MO2 is open. Never touches a program it did not start.

.EXAMPLE
    pwsh tools/autotest.ps1 -Setup -FromSave ManualSave-12
    pwsh tools/autotest.ps1
    pwsh tools/autotest.ps1 -List
    pwsh tools/autotest.ps1 -Tests rules
    pwsh tools/autotest.ps1 -Tests trouble,crew+world -Skip car
    pwsh tools/autotest.ps1 -Playtest
    pwsh tools/autotest.ps1 -Setup -FromSave ManualSave-2 -TestSave ManualSave-901
#>
[CmdletBinding()]
param(
    [switch]$Setup,
    [string]$FromSave,
    [string[]]$Tests = @('all'),
    [string[]]$Skip = @(),
    [switch]$List,
    [switch]$Playtest,
    [int]$MaxSeconds = 1200,
    [ValidatePattern('^ManualSave-9\d\d$')][string]$TestSave = 'ManualSave-900',
    [string]$Instance = 'E:\Modlists\PROJECT2077',
    [string]$BaseProfile = 'Default Modified',
    # Another test profile to run on (a copy of "Crime Empire Test"), and the mods that are
    # switched on and off in it, whatever the normal profile says: to test beside other mods.
    [string]$TestProfile = 'Crime Empire Test',
    [string[]]$Enable = @(),
    [string[]]$Disable = @(),
    [string]$Saves = (Join-Path $env:USERPROFILE 'Saved Games\CD Projekt Red\Cyberpunk 2077'),
    [string]$BackupRoot = 'D:\Backups\Modding'
)

$ErrorActionPreference = 'Stop'
if ($Playtest -and -not $PSBoundParameters.ContainsKey('Tests')) { $Tests = @('power.blank') }
$runnerMod = 'Crime Empire Test Runner'
$cet = 'bin\x64\plugins\cyber_engine_tweaks\mods\CrimeEmpire'

# From a command line a list arrives as one text with commas.
$Enable = @($Enable | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Disable = @($Disable | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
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

# The test profile follows the normal one, with the runner on top and the dev
# copy on, whichever of the dev copy and a released one the normal one uses.
function Update-TestModList {
    $lines = @(Get-Content -LiteralPath (Join-Path $baseDir 'modlist.txt') | Where-Object { $_ -notmatch "^[+-]$([regex]::Escape($runnerMod))$" })
    $head = @($lines | Where-Object { $_ -like '#*' })
    $rest = @($lines | Where-Object { $_ -notlike '#*' } | ForEach-Object {
        if ($_ -match '^[+-]Crime Empire \(dev\)$') { '+Crime Empire (dev)' } elseif ($_ -match '^[+-]Crime Empire$') { '-Crime Empire' } else { $_ }
    } | ForEach-Object {
        $name = $_.Substring(1)
        if ($name -in $Enable) { "+$name" } elseif ($name -in $Disable) { "-$name" } else { $_ }
    })
    # One the normal profile has never heard of goes on top, above everything it could clash with.
    $new = @($Enable | Where-Object { "+$_" -notin $rest })
    foreach ($name in $new) { if (-not (Test-Path -LiteralPath (Join-Path $Instance "mods\$name"))) { Stop-WithMessage "No such mod: $name" } }
    $rest = @($new | ForEach-Object { "+$_" }) + $rest
    if ($rest -notcontains '+Crime Empire (dev)') { Stop-WithMessage 'The profile has no mod "Crime Empire (dev)": deploy it first.' }
    Set-Content -LiteralPath (Join-Path $testDir 'modlist.txt') -Value ($head + "+$runnerMod" + $rest)
}

# ---- which tests -----------------------------------------------------------------

function Get-Catalogue {
    $scripts = Join-Path (Split-Path -Parent $PSScriptRoot) 'mod\r6\scripts\CrimeEmpire'
    foreach ($f in Get-ChildItem -LiteralPath $scripts -Filter '*.reds' | Sort-Object Name) {
        foreach ($m in [regex]::Matches((Get-Content -Raw -LiteralPath $f.FullName), 'CETest\.Of\("([^"]+)", "([^"]*)"\)')) {
            $name = $m.Groups[1].Value
            if ($name -notmatch '^[a-z0-9]+\.[a-z0-9]+\.(rules|world)$') { Stop-WithMessage "Bad test name in $($f.Name): $name" }
            [pscustomobject]@{ Name = $name; Tags = @($m.Groups[2].Value -split ' ' | Where-Object { $_ }) }
        }
    }
}
# One word: "all", a tag, a part of the name, or several parts in a row.
function Test-Word($Test, [string]$Word) {
    $Word -eq 'all' -or $Test.Tags -contains $Word -or ".$($Test.Name).".Contains(".$Word.")
}
function Select-Tests($From, [string[]]$Asked) {
    foreach ($one in $Asked) {
        $words = @($one -split '\+')
        $hit = @($From | Where-Object { $t = $_; -not ($words | Where-Object { -not (Test-Word $t $_) }) })
        if (-not $hit.Count) { Stop-WithMessage "No test matches '$one'. See -List." }
        $hit
    }
}

$catalogue = @(Get-Catalogue)
$twice = @($catalogue | Group-Object Name | Where-Object Count -gt 1)
if ($twice.Count) { Stop-WithMessage "Two tests are called $($twice[0].Name)" }
# Called with -File, a list arrives as one string.
$asked = @($Tests -split ',' | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$not = @($Skip -split ',' | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$picked = @(Select-Tests $catalogue $asked | ForEach-Object Name)
if ($not.Count) { $drop = @(Select-Tests $catalogue $not | ForEach-Object Name); $picked = @($picked | Where-Object { $_ -notin $drop }) }
# The rules first, being quick; otherwise in the order of the list, each once.
$chosen = @($catalogue | Where-Object { $_.Name -in $picked } | Sort-Object -Stable { $_.Name -like '*.world' })
if (-not $chosen.Count) { Stop-WithMessage 'That leaves no test to run.' }
$worlds = @($chosen | Where-Object Name -like '*.world').Count
$summary = "$($chosen.Count) of $($catalogue.Count) tests: $($chosen.Count - $worlds) rules, $worlds world"

if ($List) {
    foreach ($g in $chosen | Group-Object { $_.Name.Split('.')[0] } | Sort-Object Name) {
        Write-Host $g.Name -ForegroundColor Cyan
        foreach ($t in $g.Group) { Write-Host ('  {0,-28} {1}' -f $t.Name, ($t.Tags -join ' ')) }
    }
    Write-Host "Tags: $(($catalogue.Tags | Sort-Object -Unique) -join ', ')"
    Write-Host $summary
    exit 0
}

if (Get-Process -Name 'Cyberpunk2077', 'ModOrganizer' -ErrorAction SilentlyContinue) {
    Stop-WithMessage 'Close the game and Mod Organizer first.'
}
foreach ($p in $Instance, $baseDir, $Saves) {
    if (-not (Test-Path -LiteralPath $p)) { Stop-WithMessage "Not found: $p" }
}
# The names of the saves are cut out of their full paths, so this has to be exact.
$Saves = (Get-Item -LiteralPath $Saves).FullName.TrimEnd('\')

# ---- setup -------------------------------------------------------------------

if ($Setup) {
    if (-not $FromSave) { Stop-WithMessage 'Say which save to copy, e.g. -FromSave ManualSave-12' }
    $from = Join-Path $Saves $FromSave
    if (-not (Test-Path -LiteralPath (Join-Path $from 'sav.dat'))) { Stop-WithMessage "No such save: $from" }
    if (Test-Path -LiteralPath (Join-Path $Saves $testSave)) { Stop-WithMessage "$testSave exists among the real saves; pick another with -TestSave, ManualSave-900 to ManualSave-999." }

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

if (-not (Test-Path -LiteralPath (Join-Path $testDir "saves\$testSave\sav.dat"))) { Stop-WithMessage "No $testSave yet: run it with -Setup first." }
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
Write-Host $summary
$config = @{ save = $testSave; tests = ($chosen.Name -join ','); maxSeconds = $MaxSeconds; playtest = [bool]$Playtest }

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
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[StructLayout(LayoutKind.Sequential)] public struct LastInput { public uint size; public uint time; }
[DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LastInput l);
'@
# Brings the game this script started to the front, for the pictures. Not while
# somebody is using the PC: a window they are typing in stays where it is.
$ownKey = 0   # when this script last pressed a key itself
function Show-Game([int]$GameId) {
    if (Test-GameInFront $GameId) { return }
    $last = [CE.Win+LastInput]::new()
    $last.size = 8
    [void][CE.Win]::GetLastInputInfo([ref]$last)
    $now = [uint32]([Environment]::TickCount64 -band 0xFFFFFFFFL)
    if ($now - $last.time -lt 60000 -and $last.time -gt $script:ownKey + 200) { return }
    $window = (Get-Process -Id $GameId -ErrorAction SilentlyContinue).MainWindowHandle
    if (-not $window) { return }
    # Windows lets a program change the front window only right after a key press.
    [CE.Win]::keybd_event(0x12, 0x38, 0, [UIntPtr]::Zero)
    [void][CE.Win]::SetForegroundWindow($window)
    [CE.Win]::keybd_event(0x12, 0x38, 2, [UIntPtr]::Zero)
    $script:ownKey = [uint32]([Environment]::TickCount64 -band 0xFFFFFFFFL)
    Start-Sleep -Milliseconds 500
    Write-Host "  the game $(if (Test-GameInFront $GameId) { 'was brought to the front' } else { 'could not be brought to the front' })"
}
function Test-GameInFront([int]$GameId) {
    [uint32]$front = 0
    [void][CE.Win]::GetWindowThreadProcessId([CE.Win]::GetForegroundWindow(), [ref]$front)
    $front -eq $GameId
}
# The loading screen waits for a key. Only ever pressed with the game in front.
function Send-Space([int]$GameId) {
    Show-Game $GameId
    if (-not (Test-GameInFront $GameId)) { return }
    [CE.Win]::keybd_event(0x20, 0x39, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [CE.Win]::keybd_event(0x20, 0x39, 2, [UIntPtr]::Zero)
    $script:ownKey = [uint32]([Environment]::TickCount64 -band 0xFFFFFFFFL)
}
function Save-Screen([string]$Name, [int]$GameId) {
    Show-Game $GameId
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
$mo2 = $null
$game = $null
$timedOut = $false
try {
    # Written in here, so that it is gone again whatever goes wrong from now on.
    Set-Content -LiteralPath (Join-Path $runnerDir "$cet\autotest.json") -Value ($config | ConvertTo-Json)
    $mo2 = Start-Process -FilePath (Join-Path $Instance 'ModOrganizer.exe') -WorkingDirectory $Instance -PassThru `
        -ArgumentList '-p', "`"$testProfile`"", 'run', '-e', '"Cyberpunk 2077"'
    $deadline = $launched.AddSeconds(240)
    while (-not $game -and (Get-Date) -lt $deadline -and -not $mo2.HasExited) {
        Start-Sleep -Milliseconds 1000
        $game = Get-Process -Name 'Cyberpunk2077' -ErrorAction SilentlyContinue | Where-Object { $_.StartTime -ge $launched } | Select-Object -First 1
    }
    if ($game) {
        Write-Host "Game running (process $($game.Id))"
        $deadline = (Get-Date).AddSeconds($MaxSeconds + 180)
        $shown = 0
        $quiet = $false
        $lines = @()
        $nextKey = Get-Date
        while (-not $game.HasExited) {
            Start-Sleep -Milliseconds 200
            if ($shot = Find-Written 'autotest-shot.txt') {
                $name = (Get-Content -LiteralPath $shot -TotalCount 1) -replace '[^\w-]', ''
                Remove-Item -LiteralPath $shot
                if ($name) { Save-Screen $name $game.Id }
            }
            if ($file = Find-Written 'autotest-result.txt') {
                $lines = @(Get-Content -LiteralPath $file)
                for (; $shown -lt $lines.Count; $shown++) {
                    # The rules pass by the hundred: only their failures are worth reading.
                    if ($lines[$shown] -like 'INFO  test: *') { $quiet = $lines[$shown] -like '*.rules' }
                    if (-not $quiet -or $lines[$shown] -notmatch '^(PASS|INFO)') { Write-Host $lines[$shown] }
                }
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

# Per test: what it checked and how it went.
$tally = [ordered]@{}
$at = $null
foreach ($l in $lines) {
    if ($l -like 'INFO  test: *') { $at = $l.Substring(12); $tally[$at] = @{ Pass = 0; Fail = 0 } }
    elseif ($at -and $l -like 'PASS*') { $tally[$at].Pass++ }
    elseif ($at -and $l -like 'FAIL*') { $tally[$at].Fail++ }
}
$report = foreach ($g in $chosen | Group-Object { $_.Name.Split('.')[0] } | Sort-Object Name) {
    foreach ($t in $g.Group) {
        $r = $tally[$t.Name]
        $state = if (-not $r) { 'not run' } elseif ($r.Fail) { "FAILED  $($r.Fail) of $($r.Pass + $r.Fail)" } elseif (-not $r.Pass) { 'NOT FINISHED' } elseif (-not $done -and $t.Name -eq $at) { 'NOT FINISHED' } else { "ok  $($r.Pass)" }
        '  {0,-28} {1}' -f $t.Name, $state
    }
}
Set-Content -LiteralPath (Join-Path $out 'summary.txt') -Value $report
$again = @($chosen.Name | Where-Object { -not $tally[$_] -or $tally[$_].Fail -or -not $tally[$_].Pass -or (-not $done -and $_ -eq $at) })

Write-Host ''
$report | ForEach-Object { Write-Host $_ -ForegroundColor ($_ -cmatch 'FAILED|NOT FINISHED|not run' ? 'Red' : 'Gray') }
if ($again.Count) { Write-Host "To run only those again: pwsh tools/autotest.ps1 -Tests $($again -join ',')" -ForegroundColor Yellow }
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
if ($done -and -not $failed.Count -and -not $again.Count -and -not $crash.Count -and -not $changed.Count -and -not $timedOut) { exit 0 }
exit 1
