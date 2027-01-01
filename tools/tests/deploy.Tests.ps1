#Requires -Version 7
#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

# Tests for tools/deploy.ps1. Run them with: Invoke-Pester tools/tests
# The script is for the modding PC and writes its paths with backslashes, so they need Windows.

BeforeAll {
    . (Join-Path $PSScriptRoot 'helpers.ps1')
    $cet = 'bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire'

    # The destination is always given: the script's own default is the real MO2 folder.
    function Invoke-Deploy([string]$To, [hashtable]$With = @{}) {
        $global:LASTEXITCODE = -1
        $lines = & (Join-Path $repo 'tools/deploy.ps1') -Destination $To @With 6>&1
        @{ Code = $global:LASTEXITCODE; Text = ($lines | ForEach-Object { "$_" }) -join "`n" }
    }

    # An earlier copy of the mod, with what MO2 and the game have written into it since.
    function Add-EarlierCopy([string]$Root) {
        Add-File $Root 'meta.ini' 'of MO2'
        Add-File $Root "$cet/init.lua" 'old overlay'
        Add-File $Root "$cet/terminals.json" 'my terminals'
        Add-File $Root "$cet/terminals.json.bad" 'my damaged terminals'
        Add-File $Root "$cet/db.sqlite3" 'of CET'
        Add-File $Root 'r6/scripts/CrimeEmpire/Gone.reds' 'removed since'
        Add-File $Root 'r6/tweaks/Old/old.yaml' 'removed since'
    }
}

Describe 'deploy.ps1' -Skip:(-not $IsWindows) {
    BeforeEach {
        # Nothing is running, also when MO2 is open on the PC the tests run on.
        Mock Get-Process { }

        $repo = New-TestRepo $TestDrive 'deploy.ps1'
        Add-File $repo "mod/$cet/init.lua" 'new overlay'
        Add-File $repo 'mod/r6/scripts/CrimeEmpire/Empire.reds' 'new rules'
        $mods = Join-Path (Split-Path -Parent $repo) 'mods'
        $dest = Join-Path $mods 'Crime Empire (dev)'
    }

    Context 'deploying' {
        It 'creates the folder when it is not there' {
            $run = Invoke-Deploy $dest
            $run.Code | Should -Be 0
            Get-Tree $dest | Should -Be (Get-Tree (Join-Path $repo 'mod'))
        }

        It 'replaces an earlier copy, and keeps what MO2 and the mod wrote' {
            Add-EarlierCopy $dest
            $run = Invoke-Deploy $dest
            $run.Code | Should -Be 0
            # Files only: that no empty folder is left has a test of its own.
            Get-Tree $dest | Where-Object { $_ -notlike '*/' } | Should -Be (@(
                    'meta.ini = of MO2'
                    "$cet/init.lua = new overlay"
                    "$cet/terminals.json = my terminals"
                    "$cet/terminals.json.bad = my damaged terminals"
                    'r6/scripts/CrimeEmpire/Empire.reds = new rules'
                ) | Sort-Object)
        }

        It 'leaves no empty folders behind' {
            Add-EarlierCopy $dest
            (Invoke-Deploy $dest).Code | Should -Be 0
            Join-Path $dest 'r6/tweaks' | Should -Not -Exist
            Join-Path $dest 'r6/scripts/CrimeEmpire' | Should -Exist
        }

        It 'keeps only the meta.ini at the top' {
            Add-EarlierCopy $dest
            Add-File $dest 'r6/meta.ini'
            (Invoke-Deploy $dest).Code | Should -Be 0
            Join-Path $dest 'r6/meta.ini' | Should -Not -Exist
        }

        It 'never copies terminals of the repository over those in the game' {
            Add-EarlierCopy $dest
            Add-File $repo "mod/$cet/terminals.json" 'of the repository'
            (Invoke-Deploy $dest).Code | Should -Be 0
            Get-Content -Raw -LiteralPath (Join-Path $dest "$cet/terminals.json") | Should -Be 'my terminals'
        }

        It 'fills a mod MO2 has just made, with only its meta.ini' {
            Add-File $dest 'meta.ini' 'of MO2'
            (Invoke-Deploy $dest).Code | Should -Be 0
            Get-Content -Raw -LiteralPath (Join-Path $dest 'meta.ini') | Should -Be 'of MO2'
            Join-Path $dest 'r6/scripts/CrimeEmpire/Empire.reds' | Should -Exist
        }

        It 'touches neither the mods beside it nor the repository' {
            Add-EarlierCopy $dest
            # Its name begins with the whole name of the other.
            Add-File $mods "Crime Empire (dev) 2/$cet/init.lua" 'another mod'
            $before = Get-Tree $repo
            (Invoke-Deploy $dest).Code | Should -Be 0
            Get-Content -Raw -LiteralPath (Join-Path $mods "Crime Empire (dev) 2/$cet/init.lua") | Should -Be 'another mod'
            Get-Tree $repo | Should -Be $before
        }

        It 'deploys an add-on into a folder of its own' {
            Add-File $repo 'addons/ShiftingWars/mod/r6/scripts/ShiftingWars/ShiftingWars.reds' 'the add-on'
            $own = Join-Path $mods 'Shifting Wars (dev)'
            (Invoke-Deploy $own @{ Source = 'addons/ShiftingWars/mod' }).Code | Should -Be 0
            Get-Tree $own | Should -Be (Get-Tree (Join-Path $repo 'addons/ShiftingWars/mod'))
        }
    }

    Context '-DryRun' {
        It 'says what it would do and changes nothing' {
            Add-EarlierCopy $dest
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest @{ DryRun = $true }
            $run.Code | Should -Be 0
            Get-Tree $dest | Should -Be $before
            $lines = $run.Text -split "`n"
            $lines | Should -Contain '[dry run] keep    meta.ini'
            $lines | Should -Contain '[dry run] remove  r6\scripts\CrimeEmpire\Gone.reds'
            $lines | Should -Contain '[dry run] copy    r6\scripts\CrimeEmpire\Empire.reds'
        }

        It 'does not create the folder' {
            $run = Invoke-Deploy $dest @{ DryRun = $true }
            $run.Code | Should -Be 0
            $run.Text | Should -BeLike '*create*'
            $mods | Should -Not -Exist
        }
    }

    Context 'refusing, with everything left as it was' {
        # Not $Running: the mock runs inside the script, which has a variable of that name.
        It 'while <Open> is open' -ForEach @{ Open = 'Cyberpunk2077' }, @{ Open = 'ModOrganizer' } {
            Mock Get-Process { if ($Name -contains $Open) { [pscustomobject]@{ ProcessName = $Open } } }
            Add-EarlierCopy $dest
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike "*close $Open first*"
            Get-Tree $dest | Should -Be $before
        }

        It 'a source that is not there' {
            Add-EarlierCopy $dest
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest @{ Source = 'addons/Nothing/mod' }
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike 'Source not found*'
            Get-Tree $dest | Should -Be $before
        }

        It 'a source with nothing to copy' {
            Add-EarlierCopy $dest
            # A file that is never copied does not count.
            Add-File $repo "leftovers/$cet/terminals.json"
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest @{ Source = 'leftovers' }
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike 'Nothing to deploy*'
            Get-Tree $dest | Should -Be $before
        }

        # The one path here that is not a temporary folder, so never without -DryRun.
        It 'a whole drive' {
            $run = Invoke-Deploy ([System.IO.Path]::GetPathRoot($TestDrive)) @{ DryRun = $true }
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike '*is a whole drive*'
        }

        It 'a folder that overlaps the source: <Where>' -ForEach @(
            @{ Where = 'the source itself'; Path = 'mod' }
            @{ Where = 'one inside it'; Path = 'mod/r6' }
            @{ Where = 'one that is not there yet'; Path = 'mod/new' }
            @{ Where = 'the repository around it'; Path = '.' }
        ) {
            $before = Get-Tree $repo
            $run = Invoke-Deploy (Join-Path $repo $Path)
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike '*overlap*'
            Get-Tree $repo | Should -Be $before
        }

        It 'a link, here to the source' {
            New-Item -ItemType Directory -Path $mods | Out-Null
            New-Item -ItemType Junction -Path $dest -Target (Join-Path $repo 'mod') | Out-Null
            $before = Get-Tree $repo
            $run = Invoke-Deploy $dest
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike '*is a link to another folder*'
            Get-Tree $repo | Should -Be $before
        }

        It 'a folder that holds a link' {
            Add-EarlierCopy $dest
            $elsewhere = Join-Path (Split-Path -Parent $repo) 'elsewhere'
            Add-File $elsewhere 'mine.txt' 'not of the mod'
            New-Item -ItemType Junction -Path (Join-Path $dest 'r6/linked') -Target $elsewhere | Out-Null
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike '*is a link to another folder*'
            Get-Tree $dest | Should -Be $before
            Get-Tree $elsewhere | Should -Be 'mine.txt = not of the mod'
        }

        It 'a folder with something else at its top: <Path>' -ForEach @(
            @{ Path = 'readme.txt'; Holds = 'readme.txt' }
            @{ Path = 'saves/ManualSave-1/sav.dat'; Holds = 'saves' }
        ) {
            Add-EarlierCopy $dest
            Add-File $dest $Path
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike "*it holds $Holds.*"
            Get-Tree $dest | Should -Be $before
        }

        It 'the folder of another mod' {
            $other = Join-Path $mods 'Another Mod'
            Add-File $other 'meta.ini' 'of MO2'
            Add-File $other 'r6/scripts/Another/Another.reds' 'another mod'
            $before = Get-Tree $other
            $run = Invoke-Deploy $other
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike '*holds another mod*'
            Get-Tree $other | Should -Be $before
        }

        It 'an add-on into the folder of the mod' {
            Add-EarlierCopy $dest
            Add-File $repo 'addons/ShiftingWars/mod/r6/scripts/ShiftingWars/ShiftingWars.reds'
            $before = Get-Tree $dest
            $run = Invoke-Deploy $dest @{ Source = 'addons/ShiftingWars/mod' }
            $run.Code | Should -Be 1
            $run.Text | Should -BeLike '*holds another mod*'
            Get-Tree $dest | Should -Be $before
        }
    }
}
