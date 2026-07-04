#requires -Version 7.0
<#
.SYNOPSIS
    Runs the full JEDashboard test suite.

.DESCRIPTION
    Bootstraps Pester 5 if it is not already installed, then runs every
    *.Tests.ps1 file under Tests/. The run is also exported to
    Tests/TestResults.xml in NUnit3 format so it slots into CI pipelines.

.EXAMPLE
    ./Tests/Invoke-Tests.ps1
#>
[CmdletBinding()]
param(
    [string]$OutputFile = (Join-Path -Path $PSScriptRoot -ChildPath 'TestResults.xml'),
    [switch]$CI
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Module -ListAvailable -Name Pester | Where-Object { $_.Version -ge [version]'5.0.0' })) {
    Write-Host "Installing Pester 5..." -ForegroundColor Cyan
    Install-Module -Name Pester -Force -SkipPublisherCheck -Scope CurrentUser -MinimumVersion 5.0.0
}
Import-Module Pester -MinimumVersion 5.0.0 -Force

$config = New-PesterConfiguration
$config.Run.Path = Join-Path -Path $PSScriptRoot -ChildPath ''
$config.Run.PassThru = $true
$config.Run.Throw = $false
$config.Output.Verbosity = 'Detailed'
$config.TestResult.Enabled = $true
$config.TestResult.OutputPath = $OutputFile
$config.TestResult.OutputFormat = 'NUnit3'

$result = Invoke-Pester -Configuration $config

if ($CI -and $result.FailedCount -gt 0) {
    Write-Host ("{0} tests failed." -f $result.FailedCount) -ForegroundColor Red
    exit 1
}

Write-Host ("{0} passed, {1} failed, {2} skipped." -f $result.PassedCount, $result.FailedCount, $result.SkippedCount) -ForegroundColor Green
