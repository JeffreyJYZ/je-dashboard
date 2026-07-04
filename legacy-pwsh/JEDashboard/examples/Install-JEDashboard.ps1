# Install-JEDashboard.ps1
# One-shot installer for JEDashboard. Copies the module into
# ~/Modules/JEDashboard/<version>/ and updates $PROFILE.

[CmdletBinding()]
param(
    [string]$Path = (Join-Path -Path $PSScriptRoot -ChildPath '..'),
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$manifest = Join-Path -Path $Path -ChildPath 'JEDashboard.psd1'
if (-not (Test-Path -LiteralPath $manifest)) {
    throw "JEDashboard.psd1 not found at $manifest. Run this script from the repo root."
}
$moduleData = Import-PowerShellDataFile -LiteralPath $manifest
$version = $moduleData.ModuleVersion
$dest = Join-Path -Path $HOME -ChildPath "Modules\\JEDashboard\\$version"
Write-Host "Installing JEDashboard $version to $dest" -ForegroundColor Cyan
if (Test-Path -LiteralPath $dest) {
    if ($Force) {
        Remove-Item -LiteralPath $dest -Recurse -Force
    } else {
        throw "$dest already exists. Re-run with -Force to overwrite."
    }
}
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item -Path (Join-Path $Path '*') -Destination $dest -Recurse -Force

$importLine = "Import-Module JEDashboard -ErrorAction SilentlyContinue"
if (Test-Path -LiteralPath $PROFILE) {
    $existing = Get-Content -LiteralPath $PROFILE -Raw
    if ($existing -notmatch 'Import-Module\s+JEDashboard') {
        Add-Content -LiteralPath $PROFILE -Value "`n# JEDashboard`n$importLine"
    }
} else {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
    Set-Content -LiteralPath $PROFILE -Value "# JEDashboard`n$importLine`n"
}

Write-Host "Installed. Open a new shell and run 'inf'." -ForegroundColor Green
