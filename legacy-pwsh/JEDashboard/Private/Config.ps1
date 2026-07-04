# Config.ps1 - default and user configuration. User config is loaded from
# $env:USERPROFILE\.config\jedashboard\config.json. Unknown keys are preserved
# so plugin authors can extend the configuration safely.

Set-StrictMode -Version Latest

$script:JDDefaultConfig = [ordered]@{
    Version       = 1
    Theme         = 'Ocean'
    Mode          = 'Full'                # Full | Compact | Minimal
    Width         = 0                     # 0 = auto-detect
    ShowHeader    = $true
    ShowFooter    = $true
    ShowIcons     = $true
    UseNerdFont   = $true
    NoColor       = $false
    CacheTtl      = 300                   # seconds
    OutputFormat  = 'Box'                 # Box | Plain | Json
    Sections      = [ordered]@{
        System         = $true
        Identity       = $true
        Git            = $true
        GitHub         = $true
        Project        = $true
        Languages      = $true
        Frameworks     = $true
        Frontend       = $true
        Databases      = $true
        Cloud          = $true
        Vercel         = $true
        Editors        = $true
        AI             = $true
    }
    SectionsOrder = @('Identity','System','Git','GitHub','Project','Languages','Frontend','Frameworks','Databases','Cloud','Vercel','Editors','AI')
    ProjectPath   = ''                    # override current working directory
    Layout        = [ordered]@{
        MinWidthFull    = 100
        MinWidthCompact = 60
        ColumnsWide     = 3
        ColumnsNarrow   = 1
    }
    Plugins       = @()
    PluginPaths   = @()
    UpdateCheck   = [ordered]@{
        Enabled = $true
        Url     = 'https://api.github.com/repos/jeffreyjyz/je-dashboard/releases/latest'
    }
}

function Get-JDDefaultConfig {
    [CmdletBinding()]
    param()
    $copy = [hashtable]::new($script:JDDefaultConfig.Count)
    foreach ($k in $script:JDDefaultConfig.Keys) {
        $v = $script:JDDefaultConfig[$k]
        if ($v -is [hashtable] -or $v -is [System.Collections.Specialized.OrderedDictionary]) {
            $inner = [hashtable]::new($v.Count)
            foreach ($ik in $v.Keys) { $inner[$ik] = $v[$ik] }
            $copy[$k] = $inner
        } elseif ($v -is [System.Collections.IList]) {
            $copy[$k] = @($v)
        } else {
            $copy[$k] = $v
        }
    }
    return $copy
}

function Get-JDUserConfigPath {
    [CmdletBinding()]
    param()
    if ($env:JEDASHBOARD_CONFIG) { return $env:JEDASHBOARD_CONFIG }
    $xdg = $env:XDG_CONFIG_HOME
    $base = if ($xdg) {
        $xdg
    } elseif ($IsLinux -or $IsMacOS) {
        Join-Path -Path $HOME -ChildPath '.config'
    } elseif ($env:USERPROFILE) {
        Join-Path -Path $env:USERPROFILE -ChildPath '.config'
    } else {
        $env:TEMP
    }
    return (Join-Path -Path $base -ChildPath 'jedashboard' | Join-Path -ChildPath 'config.json')
}

function Read-JDUserConfig {
    [CmdletBinding()]
    param()
    $path = Get-JDUserConfigPath
    if (Test-Path -LiteralPath $path) {
        try {
            $raw = Get-Content -LiteralPath $path -Raw -ErrorAction Stop
            if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
            return ($raw | ConvertFrom-Json -AsHashtable)
        } catch {
            Write-Warning "JEDashboard: failed to parse user config at $path - $($_.Exception.Message)"
        }
    }
    return $null
}

function Merge-JDConfig {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Base,
        [Parameter()][hashtable]$Overlay
    )

    if (-not $Overlay) { return $Base }
    foreach ($key in $Overlay.Keys) {
        $baseVal = $Base[$key]
        $newVal  = $Overlay[$key]
        if ($baseVal -is [hashtable] -and $newVal -is [hashtable]) {
            $merged = Merge-JDConfig -Base $baseVal -Overlay $newVal
            $Base[$key] = $merged
        } elseif ($null -ne $newVal) {
            $Base[$key] = $newVal
        }
    }
    return $Base
}

function Get-JDConfig {
    [CmdletBinding()]
    param()
    $cfg = Get-JDDefaultConfig
    $user = Read-JDUserConfig
    if ($user) {
        $cfg = Merge-JDConfig -Base $cfg -Overlay $user
    }
    return $cfg
}

function Save-JDConfig {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Config
    )
    $path = Get-JDUserConfigPath
    $dir  = Split-Path -Path $path -Parent
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $Config | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $path -Encoding utf8NoBOM -Force
}
