# Dashboard.ps1 - main orchestrator. Loads all detectors, populates the
# context, then renders the dashboard using the section writers.

Set-StrictMode -Version Latest

function New-JDDashboard {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [hashtable]$Config,
        [int]$Width = 0,
        [string[]]$Sections,
        [switch]$Json,
        [switch]$Export,
        [switch]$Benchmark
    )

    if (-not $Config) { $Config = Get-JDConfig }
    $themeName = $Config.Theme
    $theme = Get-JEDTheme -Name $themeName
    if ($Config.NoColor) { $theme['NoColor'] = $true }

    $w = $Width
    if ($w -le 0 -and $Config.Width -gt 0) { $w = [int]$Config.Width }
    if ($w -le 0) { $w = Get-JDTerminalWidth }
    $ctx = [JDContext]::new($Config, $theme, $w)

    $projectPath = if ($Config.ProjectPath) { $Config.ProjectPath } else { (Get-Location).Path }
    $ctx.Cwd = $projectPath

    if ($Json -or $Export) {
        $jsonObj = [ordered]@{
            Theme    = $themeName
            Width    = $w
            Cwd      = $projectPath
            Generated = (Get-Date).ToString('o')
            Sections = [ordered]@{}
        }
    }

    $enabled = @{}
    foreach ($k in $Config.Sections.Keys) { $enabled[$k] = [bool]$Config.Sections[$k] }
    if ($Sections -and $Sections.Count -gt 0) {
        $keys = @($enabled.Keys)
        foreach ($k in $keys) { $enabled[$k] = $false }
        foreach ($s in $Sections) { $enabled[$s] = $true }
    }

    $totalSw = [System.Diagnostics.Stopwatch]::StartNew()

    if ($enabled['System'] -or $enabled['Identity']) {
        $ctx.Time('system', { $ctx.SetData('system', (Get-JDSystemInfo)) })
    }
    if ($enabled['Git']) {
        $ctx.Time('git', { $ctx.SetData('git', (Get-JDGitInfo -Path $projectPath)) })
    }
    if ($enabled['Languages']) {
        $ctx.Time('languages', { $ctx.SetData('languages', (Get-JDLanguageInfo)) })
    }
    if ($enabled['Frameworks']) {
        $ctx.Time('frameworks', { $ctx.SetData('frameworks', (Get-JDFrameworkInfo -Path $projectPath)) })
    }
    if ($enabled['Databases']) {
        $ctx.Time('databases', { $ctx.SetData('databases', (Get-JDDatabaseInfo -Path $projectPath)) })
    }
    if ($enabled['Cloud']) {
        $ctx.Time('cloud', { $ctx.SetData('cloud', (Get-JDCloudInfo)) })
    }
    if ($enabled['Editors']) {
        $ctx.Time('editors', { $ctx.SetData('editors', (Get-JDEditorInfo)) })
    }
    if ($enabled['Project']) {
        $ctx.Time('project', { $ctx.SetData('project', (Get-JDProjectInfo -Path $projectPath)) })
    }
    if ($enabled['Frontend']) {
        $ctx.Time('frontend', { $ctx.SetData('frontend', (Get-JDFrontendFrameworks -Path $projectPath)) })
    }
    if ($enabled['GitHub']) {
        $ctx.Time('github', { $ctx.SetData('github', (Get-JDGitHubInfo -Path $projectPath)) })
    }
    if ($enabled['AI']) {
        $ctx.Time('ai', { $ctx.SetData('ai', (Get-JDAIEcosystem)) })
    }
    if ($enabled['Vercel']) {
        $ctx.Time('vercel', { $ctx.SetData('vercel', (Get-JDVercelInfo -Path $projectPath)) })
    }

    if ($Json) {
        foreach ($k in $ctx.Data.Keys) { $jsonObj.Sections[$k] = $ctx.Data[$k] }
        $jsonObj.Timings = $ctx.Timings
        $jsonObj.Warnings = $ctx.Warnings
        return ($jsonObj | ConvertTo-Json -Depth 10)
    }
    if ($Export) {
        $exportObj = [ordered]@{
            Theme   = $themeName
            Cwd     = $projectPath
            Width   = $w
            Generated = (Get-Date).ToString('o')
            Data    = $ctx.Data
            Timings = $ctx.Timings
        }
        $path = Join-Path -Path (Get-Location).Path -ChildPath 'jedashboard-export.json'
        $exportObj | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $path -Encoding utf8NoBOM -Force
        return "Exported to $path"
    }

    # Render sections
    $writeMap = [ordered]@{
        'Identity'   = { Write-JDIdentitySection  -Context $ctx }
        'System'     = { Write-JDSystemSection    -Context $ctx }
        'Git'        = { Write-JDGitSection       -Context $ctx }
        'GitHub'     = { Write-JDGitHubSection    -Context $ctx }
        'Project'    = { Write-JDProjectSection   -Context $ctx }
        'Frontend'   = { Write-JDFrontendSection  -Context $ctx }
        'Languages'  = { Write-JDLanguagesSection -Context $ctx }
        'Frameworks' = { Write-JDFrameworksSection -Context $ctx }
        'Databases'  = { Write-JDDatabasesSection -Context $ctx }
        'Cloud'      = { Write-JDCloudSection     -Context $ctx }
        'Vercel'     = { Write-JDVercelSection    -Context $ctx }
        'Editors'    = { Write-JDEditorsSection   -Context $ctx }
        'AI'         = { Write-JDAISection        -Context $ctx }
    }
    foreach ($name in $Config.SectionsOrder) {
        if (-not $enabled[$name]) { continue }
        if ($writeMap.Contains($name)) { & $writeMap[$name] }
    }
    foreach ($name in $writeMap.Keys) {
        if ($enabled[$name]) { continue }
        if ($Config.SectionsOrder -contains $name) { continue }
        & $writeMap[$name]
    }

    $totalSw.Stop()
    if ($Benchmark) {
        Write-Host ("JEDashboard: total {0:N1}ms" -f $totalSw.Elapsed.TotalMilliseconds) -ForegroundColor DarkCyan
        foreach ($k in $ctx.Timings.Keys) {
            Write-Host ("  {0,-12} {1:N1}ms" -f $k, $ctx.Timings[$k]) -ForegroundColor DarkGray
        }
    }

    $box = Render-JDDashboardBox -Context $ctx
    return $box
}

function Render-JDDashboardBox {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)

    $th = $Context.Theme
    $border = $th.Border
    $borderAccent = $th.BorderAccent
    $w = $Context.Width
    $innerWidth = [Math]::Max(20, $w - 2)

    $chars = Get-JDBoxChars
    $topLeft  = [string]$chars.TopLeft
    $topRight = [string]$chars.TopRight
    $botLeft  = [string]$chars.BottomLeft
    $botRight = [string]$chars.BottomRight
    $h        = [string]$chars.Horizontal
    $v        = [string]$chars.Vertical

    $titleText = ' JEDashboard '
    $titleExpanded = ConvertFrom-HexEscape -Text $titleText
    $titleLen = Get-JDVisibleLength -Text $titleExpanded
    $titleSlot = $titleExpanded + ($h * 2)
    $titleLine = $topLeft + (Format-JDColor -Text $titleSlot -Color $borderAccent) + ($h * ($innerWidth - $titleLen - 2)) + (Format-JDColor -Text $topRight -Color $borderAccent)

    $minFull = 100
    $minCompact = 60
    $columns = 1
    if ($Context.Config -and $Context.Config.Layout) {
        if ($Context.Config.Layout.MinWidthFull)    { $minFull = $Context.Config.Layout.MinWidthFull }
        if ($Context.Config.Layout.MinWidthCompact) { $minCompact = $Context.Config.Layout.MinWidthCompact }
    }
    if     ($w -ge $minFull)    { $columns = 3 }
    elseif ($w -ge $minCompact) { $columns = 2 }

    $lines = New-Object System.Collections.Generic.List[string]
    $sectionList = @($Context.Sections.Values | Where-Object { $_.Lines.Count -gt 0 })
    $maxLines = 0
    foreach ($s in $sectionList) { if ($s.Lines.Count -gt $maxLines) { $maxLines = $s.Lines.Count } }
    $colWidth = [int][Math]::Floor($innerWidth / $columns)
    if ($colWidth -lt 24) { $colWidth = 24 }
    $gap = '   '

    for ($i = 0; $i -lt $sectionList.Count; $i += $columns) {
        $colLines = @()
        for ($c = 0; $c -lt $columns; $c++) {
            $idx = $i + $c
            $colContent = if ($idx -lt $sectionList.Count) {
                $sec = $sectionList[$idx]
                $t = $sec.Title
                $secTitleLine = (Format-JDColor -Text $t -Color $th.Title) + ' ' + (Format-JDColor -Text ("─" * [Math]::Max(1, $colWidth - $t.Length - 2)) -Color $th.Muted)
                $all = @($secTitleLine) + $sec.Lines
                ,$all
            } else { ,@() }
            $colLines += ,$colContent
        }
        $rowCount = 0
        foreach ($cl in $colLines) { if ($cl.Count -gt $rowCount) { $rowCount = $cl.Count } }
        for ($r = 0; $r -lt $rowCount; $r++) {
            $lineOut = ''
            for ($c = 0; $c -lt $columns; $c++) {
                $col = $colLines[$c]
                $content = if ($r -lt $col.Count) { $col[$r] } else { '' }
                $visible = Get-JDVisibleLength -Text (ConvertFrom-HexEscape -Text $content)
                $pad = [Math]::Max(0, $colWidth - $visible)
                $lineOut += $content + (' ' * $pad)
                if ($c -lt $columns - 1) { $lineOut += $gap }
            }
            $null = $lines.Add($lineOut)
        }
        if (($i + $columns) -lt $sectionList.Count) { $null = $lines.Add('') }
    }

    $sb = [System.Text.StringBuilder]::new()
    $null = $sb.AppendLine($titleLine)
    foreach ($ln in $lines) {
        $clean = ConvertFrom-HexEscape -Text $ln
        $len = Get-JDVisibleLength -Text $clean
        $pad = [Math]::Max(0, $innerWidth - $len - 1)
        $null = $sb.AppendLine((Format-JDColor -Text $v -Color $border) + ' ' + $ln + (' ' * $pad) + (Format-JDColor -Text $v -Color $border))
    }
    $footer = $botLeft + (Format-JDColor -Text ($h * $innerWidth) -Color $border) + (Format-JDColor -Text $botRight -Color $borderAccent)
    $null = $sb.AppendLine($footer)

    return $sb.ToString().TrimEnd("`r", "`n")
}
