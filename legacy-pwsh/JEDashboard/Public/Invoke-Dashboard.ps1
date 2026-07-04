# Public/Invoke-Dashboard.ps1 - the user facing `inf` command. Parses
# subcommands, applies overrides, and delegates to the orchestrator.

Set-StrictMode -Version Latest

function Invoke-Dashboard {
    [CmdletBinding()]
    [Alias('inf')]
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]] $Rest
    )

    $validActions = @('all','system','tools','frameworks','git','package','update','doctor','config','clear','version','help')
    $knownFlags = @('--theme','--theme=','--mode','--mode=','--width','--width=','--no-color','--color','--no-icons','--icons','--no-nerd','--json','--plain','--box','--export','--benchmark','--help','--version','-h','--sections','--sections=','--section','--section=')

    $Action = 'all'
    if ($Rest -and $Rest.Count -gt 0) {
        $first = $Rest[0]
        $isFlag = $false
        foreach ($prefix in $knownFlags) {
            if ($first.StartsWith($prefix)) { $isFlag = $true; break }
        }
        if (-not $isFlag -and $first -in $validActions) {
            $Action = $first
            if ($Rest.Count -gt 1) {
                $Rest = @($Rest[1..($Rest.Count - 1)])
            } else {
                $Rest = @()
            }
        } elseif (-not $isFlag -and -not $first.StartsWith('--') -and -not $first.StartsWith('-')) {
            $Action = $first
            if ($Rest.Count -gt 1) {
                $Rest = @($Rest[1..($Rest.Count - 1)])
            } else {
                $Rest = @()
            }
        }
    }

    $config = Get-JDConfig
    $mode = 'Full'
    $outputFormat = $config.OutputFormat
    $width = 0
    $noColor = [bool]$config.NoColor
    $showIcons = [bool]$config.ShowIcons
    $themeName = $config.Theme
    $useNerd = [bool]$config.UseNerdFont
    $benchmark = $false
    $json = $false
    $export = $false
    $customSections = $null
    $customTheme = $null
    $updateEnabled = $null

    if ($null -eq $Rest) { $Rest = @() }
    for ($i = 0; $i -lt $Rest.Count; $i++) {
        $a = $Rest[$i]
        switch -Regex ($a) {
            '^--theme=(.+)$'   { $customTheme = $Matches[1] }
            '^--theme$'        { if ($i + 1 -lt $Rest.Count) { $customTheme = $Rest[++$i] } }
            '^--mode=(.+)$'    { $mode = $Matches[1] }
            '^--mode$'         { if ($i + 1 -lt $Rest.Count) { $mode = $Rest[++$i] } }
            '^--width=(\d+)$'  { $width = [int]$Matches[1] }
            '^--width$'        { if ($i + 1 -lt $Rest.Count) { $width = [int]$Rest[++$i] } }
            '^--no-color$'     { $noColor = $true }
            '^--color$'        { $noColor = $false }
            '^--no-icons$'     { $showIcons = $false }
            '^--icons$'        { $showIcons = $true }
            '^--no-nerd$'      { $useNerd = $false }
            '^--json$'         { $json = $true; $outputFormat = 'Json' }
            '^--plain$'        { $outputFormat = 'Plain' }
            '^--box$'          { $outputFormat = 'Box' }
            '^--export$'       { $export = $true }
            '^--benchmark$'    { $benchmark = $true }
            '^--sections=(.+)$' {
                $customSections = $Matches[1] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
            }
            '^--sections$'     { if ($i + 1 -lt $Rest.Count) { $customSections = $Rest[++$i] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } } }
            '^--section=(.+)$'  {
                $customSections = @($Matches[1])
            }
            '^--section$'      { if ($i + 1 -lt $Rest.Count) { $customSections = @($Rest[++$i]) } }
            '^--help$|^-h$'   { $Action = 'help' }
            '^--version$|^--v$' { $Action = 'version' }
        }
    }

    if ($customTheme) { $themeName = $customTheme; $config.Theme = $themeName }
    if ($noColor) { $config.NoColor = $true; $script:JDNoColor = $true }
    else { $script:JDNoColor = $false }
    $script:JDUseFallback = [bool](-not $useNerd)
    $config.ShowIcons = $showIcons
    $config.UseNerdFont = $useNerd
    $config.Mode = $mode
    $config.OutputFormat = $outputFormat
    if ($width -gt 0) { $config.Width = $width }

    switch ($Action.ToLower()) {
        'help' { return Show-JDDashboardHelp }
        'version' { return Show-JDDashboardVersion }
        'config' { return Show-JDConfig }
        'clear' {
            Clear-JDCache
            return "Cache cleared."
        }
        'doctor' { return Invoke-JDDoctor }
        'update' { return Invoke-JDUpdate }
        'all' {
            return (New-JDDashboard -Config $config -Width $width -Sections $customSections -Json:$json -Export:$export -Benchmark:$benchmark)
        }
        'system' {
            $cfg = $config.Clone()
            foreach ($k in @('Identity','Git','Project','Languages','Frameworks','Databases','Cloud','Editors')) { $cfg.Sections[$k] = $false }
            $cfg.Sections['System'] = $true
            return (New-JDDashboard -Config $cfg -Width $width -Sections $customSections -Json:$json -Export:$export -Benchmark:$benchmark)
        }
        'tools' {
            $cfg = $config.Clone()
            foreach ($k in @('Identity','System','Git','Project','Frameworks','Databases','Cloud','Editors')) { $cfg.Sections[$k] = $false }
            $cfg.Sections['Languages'] = $true
            return (New-JDDashboard -Config $cfg -Width $width -Sections $customSections -Json:$json -Export:$export -Benchmark:$benchmark)
        }
        'frameworks' {
            $cfg = $config.Clone()
            foreach ($k in @('Identity','System','Git','Project','Languages','Databases','Cloud','Editors')) { $cfg.Sections[$k] = $false }
            $cfg.Sections['Frameworks'] = $true
            return (New-JDDashboard -Config $cfg -Width $width -Sections $customSections -Json:$json -Export:$export -Benchmark:$benchmark)
        }
        'git' {
            $cfg = $config.Clone()
            foreach ($k in @('Identity','System','Project','Languages','Frameworks','Databases','Cloud','Editors')) { $cfg.Sections[$k] = $false }
            $cfg.Sections['Git'] = $true
            return (New-JDDashboard -Config $cfg -Width $width -Sections $customSections -Json:$json -Export:$export -Benchmark:$benchmark)
        }
        'package' {
            $cfg = $config.Clone()
            foreach ($k in @('Identity','System','Git','Languages','Frameworks','Databases','Cloud','Editors')) { $cfg.Sections[$k] = $false }
            $cfg.Sections['Project'] = $true
            return (New-JDDashboard -Config $cfg -Width $width -Sections $customSections -Json:$json -Export:$export -Benchmark:$benchmark)
        }
        default {
            return Show-JDDashboardHelp
        }
    }
}

function Show-JDDashboardHelp {
    @"
JEDashboard - a polished developer dashboard for PowerShell 7+

USAGE
    inf                          Show the full dashboard
    inf system                   Show system info only
    inf tools                    Show installed languages/tools
    inf frameworks               Show detected frameworks
    inf git                      Show git information
    inf package                  Show project metadata
    inf doctor                   Run health checks
    inf update                   Check for module updates
    inf config                   Show effective configuration
    inf clear                    Clear the detection cache
    inf version                  Print module version

OPTIONS
    --theme=NAME                 Ocean|Arctic|Vercel|Catppuccin|TokyoNight|Nord|Dracula
    --mode=Full|Compact|Minimal  Render density
    --width=N                    Override terminal width
    --sections=a,b,c             Custom section list
    --json                       Output as JSON
    --plain                      Plain text output
    --box                        Box drawn output (default)
    --export                     Write full data to jedashboard-export.json
    --benchmark                  Print timing per section
    --no-color                   Strip ANSI escapes
    --no-icons                   Replace icons with ASCII
    --no-nerd                    Use ASCII icons (implies --no-icons)

CONFIG
    User config: $(Get-JDUserConfigPath)
    Cache dir:   $((Get-Command -Name 'Get-JDCachePath' -ErrorAction SilentlyContinue) ? (Get-JDCachePath) : '~/.local/share/JEDashboard')

Nerd Font icons are required for the best experience.
Install via: winget install --id DEVCOM.JetBrainsMonoNerdFont
"@
}

function Show-JDDashboardVersion {
    $manifest = Join-Path -Path $PSScriptRoot -ChildPath '..\\JEDashboard.psd1'
    if (Test-Path -LiteralPath $manifest) {
        try {
            $m = Import-PowerShellDataFile -LiteralPath $manifest -ErrorAction Stop
            return "JEDashboard v$($m.ModuleVersion) - $($m.Description)"
        } catch {}
    }
    return 'JEDashboard v1.0.0'
}

function Show-JDConfig {
    $cfg = Get-JDConfig
    return ($cfg | ConvertTo-Json -Depth 6)
}
