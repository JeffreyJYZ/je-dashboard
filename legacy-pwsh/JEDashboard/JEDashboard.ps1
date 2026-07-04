# JEDashboard.ps1 - module bootstrap when the module is dot-sourced directly
# in development. Mirrors the behaviour of the .psm1 loader so the developer
# can iterate without having to re-import.

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$script:ModuleRoot = $PSScriptRoot

foreach ($dir in @('Private', 'Private\Detectors', 'Public')) {
    $full = Join-Path -Path $script:ModuleRoot -ChildPath $dir
    if (Test-Path -LiteralPath $full) {
        Get-ChildItem -LiteralPath $full -Filter '*.ps1' -File |
            Sort-Object -Property Name |
            ForEach-Object { . $_.FullName }
    }
}
