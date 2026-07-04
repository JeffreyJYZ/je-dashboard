# JEDashboard root module loader.
# Dot-sources all Private and Public files in deterministic order so that
# dependencies are available before any consumer-facing function is invoked.

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$script:ModuleRoot = $PSScriptRoot

# --- Private helpers (alphabetical within each directory) ------------------
$privateDir = Join-Path -Path $script:ModuleRoot -ChildPath 'Private'
if (Test-Path -LiteralPath $privateDir) {
    Get-ChildItem -LiteralPath $privateDir -Filter '*.ps1' -File |
        Where-Object { $_.Name -notin @('Detectors') } |
        Sort-Object -Property Name |
        ForEach-Object { . $_.FullName }
}

$detectorsDir = Join-Path -Path $privateDir -ChildPath 'Detectors'
if (Test-Path -LiteralPath $detectorsDir) {
    Get-ChildItem -LiteralPath $detectorsDir -Filter '*.ps1' -File |
        Sort-Object -Property Name |
        ForEach-Object { . $_.FullName }
}

# --- Public surface ---------------------------------------------------------
$publicDir = Join-Path -Path $script:ModuleRoot -ChildPath 'Public'
if (Test-Path -LiteralPath $publicDir) {
    Get-ChildItem -LiteralPath $publicDir -Filter '*.ps1' -File |
        Sort-Object -Property Name |
        ForEach-Object { . $_.FullName }
}

# --- Aliases ----------------------------------------------------------------
if (Get-Command -Name 'inf' -ErrorAction SilentlyContinue) {
    Set-Alias -Name 'inf' -Value 'Invoke-Dashboard' -Scope Global -Force
}

# Export only the documented surface. The module exposes a single function
# (`Invoke-Dashboard`) and aliases `inf` to it. Everything else lives in
# the module scope and is reachable via the prefix-qualified name.
Export-ModuleMember -Function 'Invoke-Dashboard' -Alias @()
