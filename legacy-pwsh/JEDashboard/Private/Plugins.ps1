# Plugins.ps1 - user plugin loader. Each .ps1 in the configured plugin
# directory is dot-sourced at startup. Plugins can call
# `Add-JDPluginSection` to register extra sections.

Set-StrictMode -Version Latest

$script:JDPluginSections = [System.Collections.Generic.Dictionary[string, hashtable]]::new()
$script:JDPluginLoaded = $false

function Add-JDPluginSection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][scriptblock]$Producer,
        [string[]]$After = @()
    )
    $script:JDPluginSections[$Name] = @{
        Name     = $Name
        Title    = $Title
        Producer = $Producer
        After    = $After
    }
}

function Get-JDPluginSections {
    [CmdletBinding()]
    param()
    return $script:JDPluginSections
}

function Initialize-JDPlugins {
    [CmdletBinding()]
    param([hashtable]$Config)
    if ($script:JDPluginLoaded) { return }
    $script:JDPluginLoaded = $true
    if (-not $Config) { $Config = Get-JDConfig }
    $paths = @()
    if ($Config.PluginPaths) { $paths += @($Config.PluginPaths) }
    $pluginDir = Join-Path -Path (Split-Path -Path (Get-JDUserConfigPath) -Parent) -ChildPath 'plugins'
    $paths += $pluginDir
    foreach ($p in $paths) {
        if (Test-Path -LiteralPath $p) {
            Get-ChildItem -LiteralPath $p -Filter '*.ps1' -File -ErrorAction SilentlyContinue |
                Sort-Object -Property Name |
                ForEach-Object {
                    $pluginFile = $_.FullName
                    try { . $pluginFile } catch {
                        Write-Warning "JEDashboard plugin failed: $pluginFile - $($_.Exception.Message)"
                    }
                }
        }
    }
}
