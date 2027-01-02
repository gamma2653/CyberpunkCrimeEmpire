# What the tests of the scripts in tools\ share. Every path they write to is under the folder
# they are given, which is Pester's own temporary one.

# A small repository with one of the scripts in it. The scripts find the repository from where they
# stand, so a copy works on the copy's mod\ and dist\ and never on the real ones.
function New-TestRepo([string]$Under, [string]$Script) {
    $repo = Join-Path $Under ([System.IO.Path]::GetRandomFileName()) 'repo'
    Add-File $repo 'release.json' '{ "version": "1.2.3" }'
    Add-File $repo 'LICENSE' 'the licence'
    New-Item -ItemType Directory -Path (Join-Path $repo 'tools') | Out-Null
    Copy-Item -LiteralPath (Join-Path (Split-Path -Parent $PSScriptRoot) $Script) -Destination (Join-Path $repo 'tools')
    $repo
}

function Add-File([string]$Root, [string]$Path, [string]$Text = 'x') {
    $full = Join-Path $Root $Path
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $full) | Out-Null
    Set-Content -LiteralPath $full -Value $Text -NoNewline
}

# Every folder, and every file with what is in it: two of these are the same when nothing was touched.
function Get-Tree([string]$Root) {
    $full = (Get-Item -LiteralPath $Root -Force).FullName
    Get-ChildItem -LiteralPath $full -Recurse -Force | ForEach-Object {
        $rel = [System.IO.Path]::GetRelativePath($full, $_.FullName).Replace('\', '/')
        if ($_.PSIsContainer) { "$rel/" } else { "$rel = $(Get-Content -Raw -LiteralPath $_.FullName)" }
    } | Sort-Object
}
