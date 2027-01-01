#Requires -Version 7
#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

# Tests for tools/package.ps1. Run them with: Invoke-Pester tools/tests

BeforeAll {
    . (Join-Path $PSScriptRoot 'helpers.ps1')
    $realRepo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $cet = 'bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire'

    function Invoke-Package([hashtable]$With = @{}) {
        $null = & (Join-Path $repo 'tools/package.ps1') @With 6>&1
    }

    function Get-Zip([string]$Name) { Join-Path $repo 'dist' $Name }

    function Get-Entries([string]$Zip) {
        $archive = [System.IO.Compression.ZipFile]::OpenRead($Zip)
        try { $archive.Entries | ForEach-Object { $_.FullName } | Sort-Object } finally { $archive.Dispose() }
    }

    function Read-Entry([string]$Zip, [string]$Entry) {
        $archive = [System.IO.Compression.ZipFile]::OpenRead($Zip)
        try {
            $reader = [System.IO.StreamReader]::new($archive.GetEntry($Entry).Open())
            try { $reader.ReadToEnd() } finally { $reader.Dispose() }
        } finally { $archive.Dispose() }
    }

    # What is in dist\, whether or not the script came as far as making it.
    function Get-Dist {
        $dist = Join-Path $repo 'dist'
        if (Test-Path -LiteralPath $dist) { Get-ChildItem -LiteralPath $dist -Force | ForEach-Object { $_.Name } }
    }
}

Describe 'package.ps1' {
    BeforeEach {
        $repo = New-TestRepo $TestDrive 'package.ps1'
        Add-File $repo "mod/$cet/init.lua" 'the overlay'
        Add-File $repo 'mod/r6/scripts/CrimeEmpire/Empire.reds' 'the rules'
        Add-File $repo 'mod/archive/pc/mod/CrimeEmpire.archive' 'the pictures'
    }

    Context 'the zip' {
        It 'has the folders of the game at its root, and the licence beside the mod' {
            Invoke-Package
            Get-Entries (Get-Zip 'CrimeEmpire-1.2.3.zip') | Should -Be (@(
                    'archive/pc/mod/CrimeEmpire.archive'
                    "$cet/init.lua"
                    "$cet/LICENSE.txt"
                    'r6/scripts/CrimeEmpire/Empire.reds'
                ) | Sort-Object)
        }

        It 'holds the files as they are' {
            Invoke-Package
            $zip = Get-Zip 'CrimeEmpire-1.2.3.zip'
            Read-Entry $zip "$cet/init.lua" | Should -Be 'the overlay'
            Read-Entry $zip "$cet/LICENSE.txt" | Should -Be 'the licence'
        }

        It 'is named for the version it is given' {
            Invoke-Package @{ Version = '1.3.0-dev.4' }
            Get-Dist | Should -Be 'CrimeEmpire-1.3.0-dev.4.zip'
        }

        It 'replaces an older one of the same version' {
            Add-File $repo 'mod/r6/scripts/CrimeEmpire/Gone.reds'
            Invoke-Package
            Remove-Item -LiteralPath (Join-Path $repo 'mod/r6/scripts/CrimeEmpire/Gone.reds')
            Invoke-Package
            $entries = Get-Entries (Get-Zip 'CrimeEmpire-1.2.3.zip')
            $entries | Should -HaveCount 4
            $entries | Should -Not -Contain 'r6/scripts/CrimeEmpire/Gone.reds'
        }
    }

    Context 'what stays out' {
        It 'leaves out <_>' -ForEach @(
            'terminals.json', 'terminals.json.bad', 'CrimeEmpire.log', 'db.sqlite3'
            'autotest.json', 'autotest-result.txt', 'autotest-shot.txt'
        ) {
            Add-File $repo "mod/$cet/$_"
            Invoke-Package
            $entries = Get-Entries (Get-Zip 'CrimeEmpire-1.2.3.zip')
            $entries | Should -HaveCount 4
            $entries | Should -Not -Contain "$cet/$_"
        }

        It 'leaves out a log in any folder' {
            Add-File $repo 'mod/r6/logs/deeper/some.log'
            Invoke-Package
            Get-Entries (Get-Zip 'CrimeEmpire-1.2.3.zip') | Should -Not -Contain 'r6/logs/deeper/some.log'
        }

        It 'leaves out private voice takes: <_>' -ForEach @(
            'r6/audioware/CrimeEmpireTakes/manifest.yml'
            'r6/audioware/CrimeEmpireTakes/brick/take.ogg'
            'r6/audioware/CrimeEmpire/brick/r/take.ogg'
        ) {
            Add-File $repo "mod/$_"
            Invoke-Package
            $entries = Get-Entries (Get-Zip 'CrimeEmpire-1.2.3.zip')
            $entries | Should -HaveCount 4
            $entries | Should -Not -Contain $_
        }

        It 'packs what only looks like it: <_>' -ForEach @(
            'bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire/modules/terminals.lua'
            'bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire/modules/autotest.lua'
            'r6/audioware/CrimeEmpire/manifest.yml'
            'r6/audioware/CrimeEmpire/brick/a/line.ogg'
            'r6/audioware/CrimeEmpire/brick/h/line.ogg'
        ) {
            Add-File $repo "mod/$_"
            Invoke-Package
            Get-Entries (Get-Zip 'CrimeEmpire-1.2.3.zip') | Should -Contain $_
        }
    }

    Context 'an add-on' {
        It 'goes into a zip of its own, without the licence of the mod' {
            Add-File $repo 'addons/ShiftingWars/mod/r6/scripts/ShiftingWars/ShiftingWars.reds'
            Add-File $repo 'addons/ShiftingWars/README.md'
            Invoke-Package @{ Source = 'addons/ShiftingWars/mod'; Name = 'ShiftingWars' }
            Get-Dist | Should -Be 'ShiftingWars-1.2.3.zip'
            Get-Entries (Get-Zip 'ShiftingWars-1.2.3.zip') | Should -Be 'r6/scripts/ShiftingWars/ShiftingWars.reds'
        }

        It 'leaves the zip of the mod beside it' {
            Add-File $repo 'addons/ShiftingWars/mod/r6/scripts/ShiftingWars/ShiftingWars.reds'
            Invoke-Package @{ Version = '2.0.0' }
            Invoke-Package @{ Version = '2.0.0'; Source = 'addons/ShiftingWars/mod'; Name = 'ShiftingWars' }
            Get-Dist | Sort-Object | Should -Be @('CrimeEmpire-2.0.0.zip', 'ShiftingWars-2.0.0.zip')
        }
    }

    Context 'when it fails there is no zip' {
        It 'the source is not there' {
            { Invoke-Package @{ Source = 'addons/Nothing/mod'; Name = 'Nothing' } } | Should -Throw 'Source not found*'
            Get-Dist | Should -BeNullOrEmpty
        }

        It 'release.json has no version' {
            Add-File $repo 'release.json' '{ "name": "crime-empire" }'
            { Invoke-Package } | Should -Throw 'release.json has no version'
            Get-Dist | Should -BeNullOrEmpty
        }

        It 'the source is empty' {
            New-Item -ItemType Directory -Path (Join-Path $repo 'empty') | Out-Null
            { Invoke-Package @{ Source = 'empty' } } | Should -Throw 'Nothing to pack*'
            Get-Dist | Should -BeNullOrEmpty
        }

        It 'the source holds only what stays out: a licence alone is not a mod' {
            Add-File $repo "leftovers/$cet/terminals.json"
            { Invoke-Package @{ Source = 'leftovers' } } | Should -Throw 'Nothing to pack*'
            Get-Dist | Should -BeNullOrEmpty
        }

        # The licence is added last, when the rest is already in the zip.
        It 'a file cannot be read, and the older zip is gone too: <_>' -ForEach 'mod/r6/scripts/CrimeEmpire/Empire.reds', 'LICENSE' {
            Invoke-Package
            $held = [System.IO.File]::Open((Join-Path $repo $_), 'Open', 'Read', 'None')
            try {
                { Invoke-Package } | Should -Throw
            } finally { $held.Dispose() }
            Get-Dist | Should -BeNullOrEmpty
        }
    }
}

Describe 'What this repository packs' {
    It 'has only folders of the game at the top of <_>' -ForEach 'mod', 'addons/ShiftingWars/mod' {
        $top = @(Get-ChildItem -LiteralPath (Join-Path $realRepo $_) -Force)
        $top.Count | Should -BeGreaterThan 0
        # The folders deploy.ps1 knows.
        $top | Where-Object { -not $_.PSIsContainer -or $_.Name -notin 'archive', 'bin', 'engine', 'r6', 'red4ext' } |
            ForEach-Object { $_.Name } | Should -BeNullOrEmpty
    }

    It 'has the licence and the version where package.ps1 looks for them' {
        Join-Path $realRepo 'LICENSE' | Should -Exist
        (Get-Content -Raw -LiteralPath (Join-Path $realRepo 'release.json') | ConvertFrom-Json).version | Should -Not -BeNullOrEmpty
    }
}
