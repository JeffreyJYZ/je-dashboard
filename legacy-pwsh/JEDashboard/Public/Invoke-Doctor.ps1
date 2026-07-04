# Public/Invoke-Doctor.ps1 - run health checks on the JEDashboard
# environment and report issues with actionable fixes.

Set-StrictMode -Version Latest

function Invoke-JDDoctor {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $th = Get-JEDTheme -Name (Get-JDConfig).Theme
    $rows = [System.Collections.Generic.List[hashtable]]::new()

    # PowerShell version
    $psv = $PSVersionTable.PSVersion
    $level = if ($psv -ge [version]'7.0') { 'Good' } else { 'Bad' }
    $icon  = if ($level -eq 'Good') { (Get-JDIcon -Name 'check') } else { (Get-JDIcon -Name 'cross') }
    $rows.Add(@{ Level = $level; Icon = $icon; Message = "PowerShell $psv" })

    # OS check
    $osOk = $IsWindows -or $IsLinux -or $IsMacOS
    $level = if ($osOk) { 'Good' } else { 'Bad' }
    $icon  = if ($osOk) { (Get-JDIcon -Name 'check') } else { (Get-JDIcon -Name 'cross') }
    $rows.Add(@{ Level = $level; Icon = $icon; Message = "Platform: $([System.Environment]::OSVersion)" })

    # Terminal
    $term = $env:WT_SESSION
    $level = if ($term) { 'Good' } else { 'Warn' }
    $iconName = if ($term) { 'check' } else { 'warning' }
    $icon  = (Get-JDIcon -Name $iconName)
    $msg   = if ($term) { 'Terminal: Windows Terminal' } else { 'Terminal: unknown (Windows Terminal recommended)' }
    $rows.Add(@{ Level = $level; Icon = $icon; Message = $msg })

    # Nerd Font detection
    $font = $null
    try {
        $font = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\ConsoleHostSettings' -Name 'FontFamily' -ErrorAction SilentlyContinue).FontFamily
    } catch {}
    if (-not $font) {
        $rows.Add(@{ Level = 'Warn'; Icon = (Get-JDIcon -Name 'warning'); Message = 'Nerd Font: not detected in console host. Use Windows Terminal + a Nerd Font.' })
    } elseif ($font -notmatch 'Cascadia|Nerd|JetBrainsMono|Hack|FiraCode|Meslo') {
        $rows.Add(@{ Level = 'Warn'; Icon = (Get-JDIcon -Name 'warning'); Message = "Font: $font (no Nerd Font detected)" })
    } else {
        $rows.Add(@{ Level = 'Good'; Icon = (Get-JDIcon -Name 'check'); Message = "Font: $font" })
    }

    # Cache directory writable
    $cachePath = Get-JDCachePath
    $cacheDir  = Split-Path -Path $cachePath -Parent
    $writable = $false
    try {
        $test = Join-Path -Path $cacheDir -ChildPath '.__write_test'
        Set-Content -LiteralPath $test -Value 'ok' -ErrorAction Stop
        Remove-Item -LiteralPath $test -Force -ErrorAction SilentlyContinue
        $writable = $true
    } catch {}
    $level = if ($writable) { 'Good' } else { 'Bad' }
    $icon  = if ($writable) { (Get-JDIcon -Name 'check') } else { (Get-JDIcon -Name 'cross') }
    $rows.Add(@{ Level = $level; Icon = $icon; Message = "Cache dir: $cacheDir" })

    # git
    $gitCmd = Get-Command -Name 'git' -ErrorAction SilentlyContinue
    if ($gitCmd) {
        $gv = (& git --version 2>$null)
        if ($gv) { $gv = $gv.Split("`n")[0] }
        $rows.Add(@{ Level = 'Good'; Icon = (Get-JDIcon -Name 'check'); Message = "git: $gv" })
    } else {
        $rows.Add(@{ Level = 'Warn'; Icon = (Get-JDIcon -Name 'warning'); Message = 'git: not found (git section will be empty)' })
    }

    # ANSI / truecolor support
    $trueColor = $env:WT_SESSION -or ($env:COLORTERM -match 'truecolor') -or ($env:TERM -match '256color') -or ($env:TERM -match 'xterm')
    $level = if ($trueColor) { 'Good' } else { 'Warn' }
    $iconName = if ($trueColor) { 'check' } else { 'warning' }
    $icon  = (Get-JDIcon -Name $iconName)
    $msg   = if ($trueColor) { 'TrueColor: supported' } else { 'TrueColor: unknown' }
    $rows.Add(@{ Level = $level; Icon = $icon; Message = $msg })

    # No color
    if ($env:NO_COLOR) {
        $rows.Add(@{ Level = 'Warn'; Icon = (Get-JDIcon -Name 'warning'); Message = 'NO_COLOR set: dashboard will be colorless' })
    }

    $sb = [System.Text.StringBuilder]::new()
    $null = $sb.AppendLine((Format-JDColor -Text " JEDashboard Doctor " -Color $th.Title))
    foreach ($r in $rows) {
        $color = switch ($r.Level) { 'Good' { $th.Good } 'Warn' { $th.Warn } 'Bad' { $th.Bad } default { $th.Accent } }
        $line = (Format-JDColor -Text (' ' + $r.Icon + ' ') -Color $color) +
                (Format-JDColor -Text ("{0,-7}" -f $r.Level) -Color $color) +
                (Format-JDColor -Text $r.Message -Color $th.Value)
        $null = $sb.AppendLine($line)
    }
    return $sb.ToString().TrimEnd("`r", "`n")
}

function Invoke-JDUpdate {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $th = Get-JEDTheme -Name (Get-JDConfig).Theme
    $cfg = Get-JDConfig
    if (-not $cfg.UpdateCheck.Enabled) {
        return (Format-JDColor -Text 'Update check disabled in config.' -Color $th.Warn)
    }

    $url = $cfg.UpdateCheck.Url
    try {
        $release = Invoke-RestMethod -Uri $url -TimeoutSec 6 -Headers @{ 'User-Agent' = 'JEDashboard' } -ErrorAction Stop
        $latest = ($release.tag_name -replace '^v', '')
        $current = (Get-Module -Name JEDashboard -ErrorAction SilentlyContinue | Select-Object -First 1).Version
        if (-not $current) { $current = [version]'1.0.0' }
        $latestV = [version]($latest -replace '[^\d.]', '')
        if ($latestV -gt $current) {
            return (Format-JDColor -Text "Update available: $current -> $latestV" -Color $th.Warn) + "`n" + (Format-JDColor -Text $release.html_url -Color $th.Subtle)
        }
        return (Format-JDColor -Text "JEDashboard is up to date ($current)." -Color $th.Good)
    } catch {
        return (Format-JDColor -Text "Could not check for updates: $($_.Exception.Message)" -Color $th.Warn)
    }
}
