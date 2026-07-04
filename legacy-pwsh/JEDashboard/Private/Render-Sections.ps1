# Render-Sections.ps1 - turn a JDContext into rendered output. Each
# section knows how to format itself; the orchestrator decides layout and
# style based on the active theme and the terminal width.

Set-StrictMode -Version Latest

function Format-JDSectionTitle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][hashtable]$Theme,
        [string]$Icon = $null
    )
    $iconPart = ''
    if ($Icon) { $iconPart = (Format-JDColor -Text $Icon -Color $Theme.Accent) + ' ' }
    return $iconPart + (Format-JDColor -Text $Title -Color $Theme.Title)
}

function Format-JDCompactLine {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][hashtable]$Theme,
        [hashtable[]]$Items = @(),
        [string]$TitleIcon = $null,
        [int]$Indent = 0
    )
    $indentStr = ' ' * $Indent
    $iconStr = ''
    if ($TitleIcon) { $iconStr = (Format-JDColor -Text (Get-JDIcon -Name $TitleIcon) -Color $Theme.Accent) + ' ' }
    $titleText = $indentStr + $iconStr + (Format-JDColor -Text $Title -Color $Theme.Title)
    if (-not $Items -or $Items.Count -eq 0) { return $titleText }
    $parts = @()
    foreach ($it in $Items) {
        $ic = ''
        if ($it.ContainsKey('Icon') -and $it.Icon) { $ic = (Format-JDColor -Text (Get-JDIcon -Name $it.Icon) -Color $Theme.Muted) + ' ' }
        $color = if ($it.ContainsKey('Color') -and $it.Color) { $it.Color } else { $Theme.Value }
        $name  = Format-JDColor -Text ([string]$it['Name']) -Color $color
        $verRaw = if ($it.ContainsKey('Version')) { $it['Version'] } else { $null }
        $tagRaw = if ($it.ContainsKey('Tag'))     { $it['Tag'] }     else { $null }
        $ver   = if ($verRaw) { ' ' + (Format-JDColor -Text ([string]$verRaw) -Color $Theme.Muted) } else { '' }
        $tag   = if ($tagRaw) { ' ' + (Format-JDColor -Text ([string]$tagRaw) -Color $Theme.Muted) } else { '' }
        $parts += $ic + $name + $ver + $tag
    }
    $sep = (Format-JDColor -Text ' | ' -Color $Theme.Subtle)
    return $titleText + '    ' + ($parts -join $sep)
}

function Get-JDPlatformIcon {
    [CmdletBinding()]
    param()
    if ($IsWindows) { return Get-JDIcon -Name 'windows' }
    if ($IsMacOS)   { return Get-JDIcon -Name 'apple' }
    return Get-JDIcon -Name 'linux'
}

function Write-JDIdentitySection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Identity', 'Identity')

    $sys = $Context.GetData('system')
    if (-not $sys) { return }

    $user = $sys.Username
    $host = $sys.Hostname
    $os   = $sys.Edition
    $build = $sys.Build
    $arch  = $sys.Architecture
    $timeStr = $sys.CurrentTime
    $time  = if ($timeStr -is [datetime]) { $timeStr } else { [datetime]::Parse($timeStr) }
    $tz    = $sys.Timezone
    $uptimeSeconds = if ($sys.Uptime -is [string]) { ConvertTo-JDDoubleSafe -Value $sys.Uptime } elseif ($sys.Uptime -is [valuetype]) { [double]$sys.Uptime.TotalSeconds } else { 0 }
    $uptimeSpan = [System.TimeSpan]::FromSeconds($uptimeSeconds)
    $uptime = Get-JDUptime -Uptime $uptimeSpan
    $platform = Get-JDPlatformIcon

    if ($cfg.Sections.Identity) {
        $userKv = (Format-JDColor -Text (Get-JDIcon -Name 'user') -Color $th.Accent) + ' ' + (Format-JDColor -Text $user -Color $th.User) + ' ' + (Format-JDColor -Text '@' -Color $th.Muted) + ' ' + (Format-JDColor -Text $host -Color $th.Host)
        $sec.Add($userKv)

        $osKv = (Format-JDColor -Text $platform -Color $th.Accent) + ' ' + (Format-JDColor -Text ($os ?? 'Unknown') -Color $th.Value)
        if ($build) { $osKv += ' ' + (Format-JDColor -Text "build $build" -Color $th.Muted) }
        if ($arch)  { $osKv += ' ' + (Format-JDColor -Text $arch -Color $th.Secondary) }
        $sec.Add($osKv)

        $timeKv = (Format-JDColor -Text (Get-JDIcon -Name 'clock') -Color $th.Accent) + ' ' + (Format-JDColor -Text $time.ToString('HH:mm') -Color $th.Value) + ' ' + (Format-JDColor -Text $time.ToString('yyyy-MM-dd') -Color $th.Muted)
        if ($tz) { $timeKv += ' ' + (Format-JDColor -Text $tz.Id -Color $th.Subtle) }
        $sec.Add($timeKv)

        if ($uptime) {
            $upKv = (Format-JDColor -Text (Get-JDIcon -Name 'lightning') -Color $th.Accent) + ' ' + (Format-JDColor -Text $uptime -Color $th.Value)
            $sec.Add($upKv)
        }
    }
}

function Write-JDSystemSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('System', 'System')
    $sys = $Context.GetData('system')
    if (-not $sys) { return }

    $cpu = $sys.Cpu
    $mem = $sys.Memory
    $dsk = $sys.Disk
    $gpu = $sys.Gpu
    $bat = $sys.Battery
    $net = $sys.Network
    $sh  = $sys.Shell
    $tty = $sys.Terminal

    if ($cpu -and $cpu.Model) {
        $cpuKv = (Format-JDColor -Text (Get-JDIcon -Name 'cpu') -Color $th.CPU) + ' ' + (Format-JDColor -Text $cpu.Model -Color $th.Value)
        $sec.Add($cpuKv)
        $meta = @()
        if ($cpu.Cores)    { $meta += "$($cpu.Cores)c" }
        if ($cpu.Threads -and $cpu.Threads -ne $cpu.Cores) { $meta += "$($cpu.Threads)t" }
        if ($cpu.SpeedGhz) { $meta += ('{0:N1}GHz' -f $cpu.SpeedGhz) }
        if ($cpu.Load -ne $null) { $meta += ('load {0}%' -f $cpu.Load) }
        if ($meta.Count -gt 0) {
            $sec.Add('  ' + (Format-JDColor -Text 'spec' -Color $th.Subtle) + ' ' + (Format-JDColor -Text ($meta -join ' / ') -Color $th.Muted))
        }
    }

    if ($mem) {
        $memColor = if ($mem.UsedPercent -gt 85) { $th.Bad } elseif ($mem.UsedPercent -gt 70) { $th.Warn } else { $th.Good }
        $memKv = (Format-JDColor -Text (Get-JDIcon -Name 'ram') -Color $th.RAM) + ' ' + (Format-JDColor -Text ('{0:N1}/{1:N1} GB' -f $mem.UsedGb, $mem.TotalGb) -Color $th.Value) + ' ' + (Format-JDColor -Text (Format-JDPercent -Value $mem.UsedPercent) -Color $memColor)
        $sec.Add($memKv)
        if ($mem.SwapTotalGb -gt 0) {
            $swapKv = (Format-JDColor -Text (Get-JDIcon -Name 'swap') -Color $th.Muted) + ' ' + (Format-JDColor -Text ('swap {0:N1}/{1:N1} GB' -f $mem.SwapUsedGb, $mem.SwapTotalGb) -Color $th.Muted)
            $sec.Add($swapKv)
        }
    }

    if ($dsk -and $dsk.TotalGb) {
        $dskColor = if ($dsk.UsedPercent -gt 90) { $th.Bad } elseif ($dsk.UsedPercent -gt 75) { $th.Warn } else { $th.Good }
        $dskKv = (Format-JDColor -Text (Get-JDIcon -Name 'disk') -Color $th.Disk) + ' ' + (Format-JDColor -Text ('{0:N1}/{1:N1} GB' -f $dsk.UsedGb, $dsk.TotalGb) -Color $th.Value) + ' ' + (Format-JDColor -Text (Format-JDPercent -Value $dsk.UsedPercent) -Color $dskColor)
        $sec.Add($dskKv)
    }

    if ($gpu -and $gpu.Model) {
        $gpuKv = (Format-JDColor -Text (Get-JDIcon -Name 'gpu') -Color $th.GPU) + ' ' + (Format-JDColor -Text $gpu.Model -Color $th.Value)
        $sec.Add($gpuKv)
        if ($gpu.VramGb) {
            $sec.Add('  ' + (Format-JDColor -Text 'vram' -Color $th.Subtle) + ' ' + (Format-JDColor -Text ('{0:N0}GB' -f $gpu.VramGb) -Color $th.Muted))
        }
    }

    if ($bat -and $bat.Present) {
        $icon = if ($bat.Percent -ge 80) { 'battery_full' }
                elseif ($bat.Percent -ge 50) { 'battery_3' }
                elseif ($bat.Percent -ge 20) { 'battery_2' }
                elseif ($bat.Percent -ge 10) { 'battery_1' }
                else { 'battery_empty' }
        $batKv = (Format-JDColor -Text (Get-JDIcon -Name $icon) -Color $th.Battery) + ' ' + (Format-JDColor -Text ('{0}% {1}' -f $bat.Percent, $bat.Status) -Color $th.Value)
        $sec.Add($batKv)
    } elseif ($bat -and -not $bat.Present) {
        $batKv = (Format-JDColor -Text (Get-JDIcon -Name 'plug') -Color $th.Battery) + ' ' + (Format-JDColor -Text 'AC' -Color $th.Value)
        $sec.Add($batKv)
    }

    if ($net -and $net.Connected) {
        $icon = if ($net.Type -eq 'Wi-Fi') { 'wifi' } elseif ($net.Type -eq 'Ethernet') { 'ethernet' } else { 'network' }
        $netKv = (Format-JDColor -Text (Get-JDIcon -Name $icon) -Color $th.Network) + ' ' + (Format-JDColor -Text ($net.Type ?? 'Network') -Color $th.Value)
        if ($net.Ssid)      { $netKv += ' ' + (Format-JDColor -Text $net.Ssid -Color $th.Subtle) }
        if ($net.Adapter)   { $netKv += ' ' + (Format-JDColor -Text $net.Adapter -Color $th.Muted) }
        $sec.Add($netKv)
    }

    if ($sh -and $sh.Name) {
        $shKv = (Format-JDColor -Text (Get-JDIcon -Name 'terminal') -Color $th.Accent) + ' ' + (Format-JDColor -Text $sh.Name -Color $th.Value)
        if ($sh.Version) { $shKv += ' ' + (Format-JDColor -Text $sh.Version -Color $th.Muted) }
        $sec.Add($shKv)
    }
    if ($tty -and $tty.Type) {
        $tKv = (Format-JDColor -Text (Get-JDIcon -Name 'monitor') -Color $th.Accent) + ' ' + (Format-JDColor -Text $tty.Type -Color $th.Value)
        if ($tty.Width) { $tKv += ' ' + (Format-JDColor -Text ('{0}x{1}' -f $tty.Width, $tty.Height) -Color $th.Muted) }
        $sec.Add($tKv)
    }
}

function Write-JDGitSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Git', 'Git')
    $git = $Context.GetData('git')
    if (-not $git -or -not $git.IsRepo) {
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'git_branch') -Color $th.Muted) + ' ' + (Format-JDColor -Text 'Not a git repository' -Color $th.Subtle))
        return
    }

    $branch = $git.Branch
    $detached = $git.Detached
    $repoName = Split-Path -Path $git.Path -Leaf

    $branchKv = (Format-JDColor -Text (Get-JDIcon -Name 'git_branch') -Color $th.GitBranch) + ' ' + (Format-JDColor -Text $repoName -Color $th.Title) + ' ' + (Format-JDColor -Text $branch -Color $th.Value)
    if ($detached) { $branchKv += ' ' + (Format-JDColor -Text '(detached)' -Color $th.Warn) }
    $sec.Add($branchKv)

    $indicators = @()
    if ($git.Ahead)  { $indicators += (Format-JDColor -Text ('⇡{0}' -f $git.Ahead)  -Color $th.GitAhead) }
    if ($git.Behind) { $indicators += (Format-JDColor -Text ('⇣{0}' -f $git.Behind) -Color $th.GitBehind) }
    if ($git.Staged) { $indicators += (Format-JDColor -Text ('+{0}' -f $git.Staged)  -Color $th.GitStaged) }
    if ($git.Modified) { $indicators += (Format-JDColor -Text ('~{0}' -f $git.Modified) -Color $th.GitModified) }
    if ($git.Untracked) { $indicators += (Format-JDColor -Text ('?{0}' -f $git.Untracked) -Color $th.GitUntracked) }
    if ($git.Conflicted) { $indicators += (Format-JDColor -Text ('!{0}' -f $git.Conflicted) -Color $th.GitConflict) }
    if ($git.StashCount) { $indicators += (Format-JDColor -Text ('≡{0}' -f $git.StashCount) -Color $th.Subtle) }
    if ($indicators.Count -gt 0) {
        $sec.Add(($indicators -join ' '))
    } else {
        $sec.Add((Format-JDColor -Text 'clean' -Color $th.Good))
    }

    if ($git.LatestShort) {
        $agePart = ''
        if ($git.LatestAge) { $agePart = ' ' + (Format-JDColor -Text $git.LatestAge -Color $th.Subtle) }
        $commitKv = (Format-JDColor -Text (Get-JDIcon -Name 'git_commit') -Color $th.Accent) + ' ' + (Format-JDColor -Text $git['LatestShort'] -Color $th.Value) + ' ' + (Format-JDColor -Text ($git['LatestSubject'] ?? '') -Color $th.Muted) + $agePart
        $sec.Add($commitKv)
    }
    if ($git.RemoteUrl) {
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'globe') -Color $th.Subtle) + ' ' + (Format-JDColor -Text $git.RemoteUrl -Color $th.Subtle))
    }
    if ($git.SizePretty) {
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'cube') -Color $th.Subtle) + ' ' + (Format-JDColor -Text $git.SizePretty -Color $th.Subtle) + (Format-JDColor -Text ' repo' -Color $th.Muted))
    }
}

function Write-JDLanguagesSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Languages', 'Tools')
    $langs = $Context.GetData('languages')
    if (-not $langs) { return }

    $groups = [ordered]@{
        'Node'   = @('node','npm','pnpm','yarn','bun','deno','npx')
        'Rust'   = @('rustc','cargo','rustup')
        'C/C++'  = @('gcc','g++','clang','clang++','cmake','ninja','make','mingw','msvc')
        'Go'     = @('go')
        'Python' = @('python','python3','uv','pip','poetry')
        'Java'   = @('java','javac','gradle','maven')
        '.NET'   = @('dotnet')
        'Zig'    = @('zig')
        'PHP'    = @('php','composer')
        'Ruby'   = @('ruby','gem','bundler')
    }
    foreach ($group in $groups.Keys) {
        $items = @()
        foreach ($k in $groups[$group]) {
            if ($langs[$k]) {
                $items += @{ Icon = $k; Name = $k; Version = $langs[$k] }
            }
        }
        if ($items.Count -gt 0) {
            $sec.Add((Format-JDCompactLine -Title $group -Theme $th -Items $items))
        }
    }
}

function Write-JDFrameworksSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Frameworks', 'Frameworks')
    $fw  = $Context.GetData('frameworks')
    if (-not $fw) { return }

    $groups = [ordered]@{
        'Frontend' = 'Frontend'
        'Desktop'  = 'Desktop'
        'Backend'  = 'Backend'
        'Meta'     = 'Meta'
        'Css'      = 'CSS'
    }
    foreach ($k in $groups.Keys) {
        $list = $fw[$k]
        if ($list -and $list.Count -gt 0) {
            $items = @()
            foreach ($f in $list) {
                $ver = $fw.Raw[$f]
                $items += @{ Icon = $f; Name = $f; Version = $ver }
            }
            $sec.Add((Format-JDCompactLine -Title $groups[$k] -Theme $th -Items $items -TitleIcon 'framework'))
        }
    }
    if ($fw.Other -and $fw.Other.Count -gt 0) {
        $items = @()
        foreach ($o in $fw.Other) {
            $items += @{ Icon = 'tools'; Name = $o }
        }
        $sec.Add((Format-JDCompactLine -Title 'Detected' -Theme $th -Items $items))
    }
}

function Write-JDDatabasesSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Databases', 'Databases')
    $db  = $Context.GetData('databases')
    if (-not $db -or -not $db.Found -or $db.Found.Count -eq 0) { return }
    $items = @()
    foreach ($d in $db.Found) {
        $items += @{ Icon = $d; Name = $d; Version = $db.Versions[$d] }
    }
    $sec.Add((Format-JDCompactLine -Title 'Databases' -Theme $th -Items $items -TitleIcon 'database'))
}

function Write-JDCloudSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Cloud', 'Cloud')
    $cl  = $Context.GetData('cloud')
    if (-not $cl -or -not $cl.Found -or $cl.Found.Count -eq 0) { return }
    $items = @()
    foreach ($c in $cl.Found) {
        $items += @{ Icon = $c; Name = $c; Version = $cl.Versions[$c] }
    }
    $sec.Add((Format-JDCompactLine -Title 'Cloud' -Theme $th -Items $items -TitleIcon 'cloud'))
}

function Write-JDEditorsSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Editors', 'Editors')
    $ed  = $Context.GetData('editors')
    if (-not $ed -or -not $ed.Found -or $ed.Found.Count -eq 0) { return }
    $items = @()
    foreach ($e in $ed.Found) {
        $items += @{ Icon = $e; Name = $e; Version = $ed.Versions[$e] }
    }
    $sec.Add((Format-JDCompactLine -Title 'Editors' -Theme $th -Items $items -TitleIcon 'editor'))
}

function Write-JDProjectSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $cfg = $Context.Config
    $th  = $Context.Theme
    $sec = $Context.Section('Project', 'Project')
    $prj = $Context.GetData('project')
    if (-not $prj) { return }

    if ($prj.Package) {
        $p = $prj.Package
        $name = $p.Name ?? (Split-Path -Path $prj.Path -Leaf)
        $pm = $p.PackageManager
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'package') -Color $th.Project) + ' ' + (Format-JDColor -Text $name -Color $th.Title) + ' ' + (Format-JDColor -Text $p.Version -Color $th.Muted))
        $sec.Add('  ' + (Format-JDColor -Text 'pm' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $pm -Color $th.Value))
        if ($p.Framework) { $sec.Add('  ' + (Format-JDColor -Text 'framework' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $p.Framework -Color $th.Value)) }
        $sec.Add('  ' + (Format-JDColor -Text 'scripts' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $p.ScriptsCount -Color $th.Value))
        $sec.Add('  ' + (Format-JDColor -Text 'deps' -Color $th.Subtle) + ' ' + (Format-JDColor -Text ('{0} dev {1}' -f $p.DependencyCount, $p.DevDependencyCount) -Color $th.Value))
    }
    if ($prj.Cargo) {
        $c = $prj.Cargo
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'rust') -Color $th.Project) + ' ' + (Format-JDColor -Text ($c.Name ?? 'cargo') -Color $th.Title) + ' ' + (Format-JDColor -Text ('ed{0}' -f $c.Edition) -Color $th.Muted))
        if ($c.Version) { $sec.Add('  ' + (Format-JDColor -Text $c.Version -Color $th.Value)) }
    }
    if ($prj.Python) {
        $py = $prj.Python
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'python') -Color $th.Project) + ' ' + (Format-JDColor -Text ($py.Name ?? 'python') -Color $th.Title) + ' ' + (Format-JDColor -Text ($py.Version ?? '') -Color $th.Muted))
    }
    if ($prj.Go) {
        $go = $prj.Go
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'go') -Color $th.Project) + ' ' + (Format-JDColor -Text ($go.Module ?? 'go') -Color $th.Title) + ' ' + (Format-JDColor -Text ('go{0}' -f $go.Go) -Color $th.Muted))
    }
    if ($prj.Dotnet) {
        $dn = $prj.Dotnet
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'dotnet') -Color $th.Project) + ' ' + (Format-JDColor -Text $dn.Name -Color $th.Title))
    }

    $pType = Get-JDProjectType -Path $prj.Path
    if ($pType) {
        $sec.Add('  ' + (Format-JDColor -Text 'type' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $pType -Color $th.Value))
    }
}

function Write-JDGitHubSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $th = $Context.Theme
    $gh = $Context.GetData('github')
    if (-not $gh -or (-not $gh.User -and $gh.RepoCount -eq 0 -and -not $gh.CurrentRepo.IsGitHub)) { return }
    $sec = $Context.Section('GitHub', 'GitHub')
    if ($gh.User) {
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'user') -Color $th.GitBranch) + ' ' + (Format-JDColor -Text $gh.User -Color $th.Title))
    }
    if ($gh.RepoCount -gt 0 -or $gh.PrivateRepos -gt 0) {
        $parts = @()
        if ($gh.PublicRepos -gt 0)  { $parts += ('{0} public' -f $gh.PublicRepos) }
        if ($gh.PrivateRepos -gt 0) { $parts += ('{0} private' -f $gh.PrivateRepos) }
        if ($parts.Count -eq 0)     { $parts += '0' }
        $sec.Add('  ' + (Format-JDColor -Text 'repos' -Color $th.Subtle) + ' ' + (Format-JDColor -Text ($parts -join ' + ') -Color $th.Value))
    }
    if ($gh.CurrentRepo.IsGitHub) {
        $cr = $gh.CurrentRepo
        $label = '{0}/{1}' -f $cr.Owner, $cr.Name
        $sec.Add('  ' + (Format-JDColor -Text 'repo' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $label -Color $th.Value))
        if ($cr.Url) { $sec.Add('  ' + (Format-JDColor -Text $cr.Url -Color $th.Muted)) }
    }
    if ($gh.TopStarred -and @($gh.TopStarred).Count -gt 0) {
        $sec.Add('  ' + (Format-JDColor -Text (Get-JDIcon -Name 'star') -Color $th.Warn) + ' ' + (Format-JDColor -Text 'top starred' -Color $th.Subtle))
        foreach ($r in @($gh.TopStarred)) {
            $label = if ($r.FullName) { [string]$r.FullName } else { [string]$r.Name }
            $sec.Add('    ' + (Format-JDColor -Text $label -Color $th.Value) + ' ' + (Format-JDColor -Text ('[{0}*]' -f [int]$r.Stars) -Color $th.Muted))
        }
    }
    if ($gh.TopPushed -and @($gh.TopPushed).Count -gt 0) {
        $sec.Add('  ' + (Format-JDColor -Text (Get-JDIcon -Name 'clock') -Color $th.Accent) + ' ' + (Format-JDColor -Text 'recent push' -Color $th.Subtle))
        foreach ($r in @($gh.TopPushed)) {
            $label = if ($r.FullName) { [string]$r.FullName } else { [string]$r.Name }
            $when = ''
            if ($r.PushedAt) {
                $dt = if ($r.PushedAt -is [datetime]) { $r.PushedAt } else {
                    try { [datetime]::Parse([string]$r.PushedAt, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind) } catch { $null }
                }
                if ($dt) {
                    $span = (Get-Date).ToUniversalTime() - $dt.ToUniversalTime()
                    $days = [int]$span.TotalDays
                    if ($days -lt 1) { $when = 'today' }
                    elseif ($days -lt 2) { $when = '1d' }
                    elseif ($days -lt 30) { $when = '{0}d' -f $days }
                    elseif ($days -lt 365) { $when = '{0}mo' -f [int]($days/30) }
                    else { $when = '{0}y' -f [int]($days/365) }
                }
            }
            $extra = if ($when) { ' ' + (Format-JDColor -Text $when -Color $th.Muted) } else { '' }
            $sec.Add('    ' + (Format-JDColor -Text $label -Color $th.Value) + $extra)
        }
    }
}

function Write-JDFrontendSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $th = $Context.Theme
    $fe = $Context.GetData('frontend')
    if (-not $fe -or -not $fe.HasPackageJson) { return }
    $sec = $Context.Section('Frontend', 'Frontend')
    $items = @()
    foreach ($f in $fe.Frameworks) {
        $items += @{ Icon = 'package'; Name = $f }
    }
    if ($items.Count -eq 0) {
        $items += @{ Icon = 'package'; Name = 'Node' }
    }
    $sec.Add((Format-JDCompactLine -Title 'Frontend' -Theme $th -Items $items -TitleIcon 'package'))
    if ($fe.PackageManager -or $fe.HasTypeScript) {
        $meta = @()
        if ($fe.PackageManager) { $meta += "pm $($fe.PackageManager)" }
        if ($fe.HasTypeScript)  { $meta += 'lang TypeScript' }
        if ($meta.Count -gt 0) {
            $sec.Add('  ' + (Format-JDColor -Text ($meta -join ' / ') -Color $th.Muted))
        }
    }
}

function Write-JDAISection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $th = $Context.Theme
    $ai = $Context.GetData('ai')
    if (-not $ai) { return }
    $sec = $Context.Section('AI', 'AI')
    if ($ai.Detected.Count -eq 0) {
        $sec.Add((Format-JDColor -Text 'none' -Color $th.Muted))
        return
    }
    $items = @()
    foreach ($svc in $ai.Detected) {
        $items += @{ Icon = 'ai'; Name = $svc.Name; Tag = $svc.Status }
    }
    $sec.Add((Format-JDCompactLine -Title 'AI' -Theme $th -Items $items -TitleIcon 'ai'))
    if ($ai.Clis -and $ai.Clis.Count -gt 0) {
        $sec.Add('  ' + (Format-JDColor -Text 'clis' -Color $th.Subtle) + ' ' + (Format-JDColor -Text ($ai.Clis -join ', ') -Color $th.Value))
    }
}

function Get-JDTimeAgoShort {
    [CmdletBinding()]
    [OutputType([string])]
    param([long]$UnixMs)
    if ($UnixMs -le 0) { return '' }
    $dt = [datetimeoffset]::FromUnixTimeMilliseconds($UnixMs)
    $span = (Get-Date).ToUniversalTime() - $dt.UtcDateTime
    $days = [int]$span.TotalDays
    if ($days -lt 1)   { $h = [int]$span.TotalHours; if ($h -lt 1) { $m = [int]$span.TotalMinutes; return ('{0}m' -f [Math]::Max(0, $m)) } return ('{0}h' -f $h) }
    if ($days -lt 30)  { return ('{0}d' -f $days) }
    if ($days -lt 365) { return ('{0}mo' -f [int]($days/30)) }
    return ('{0}y' -f [int]($days/365))
}

function Get-JDStateTag {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$State, [hashtable]$Theme)
    $th = $Theme
    $s = if ($State) { $State.ToUpper() } else { '' }
    switch ($s) {
        'READY'    { return (Format-JDColor -Text ' Ready ' -Color $th.Good) }
        'BUILDING' { return (Format-JDColor -Text ' Build ' -Color $th.Warn) }
        'ERROR'    { return (Format-JDColor -Text ' Error ' -Color $th.Bad)  }
        'CANCELED' { return (Format-JDColor -Text ' Cancel' -Color $th.Muted) }
        default    { return (Format-JDColor -Text (' ' + $s + ' ') -Color $th.Muted) }
    }
}

function Get-JDShortVercelUrl {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Url)
    if (-not $Url) { return '' }
    $clean = $Url -replace '^https?://',''
    if ($clean -match '^(?<p>.+)-(?<h>[A-Za-z0-9]{6,12})-[A-Za-z0-9-]+\.vercel\.app$') {
        return ('{0}-{1}.vercel.app' -f $Matches['p'], $Matches['h'])
    }
    if ($clean -match '^[A-Za-z0-9.-]+\.vercel\.app$') { return $clean }
    if ($clean.Length -gt 40) { return $clean.Substring(0, 37) + '...' }
    return $clean
}

function Write-JDVercelSection {
    [CmdletBinding()]
    param([Parameter(Mandatory)][JDContext]$Context)
    $th = $Context.Theme
    $vr = $Context.GetData('vercel')
    if (-not $vr) { return }
    $hasContent = $vr.Account -or $vr.ContextName -or ($vr.Projects -and $vr.Projects.Count -gt 0)
    if (-not $hasContent) { return }
    $sec = $Context.Section('Vercel', 'Vercel')
    if ($vr.Account) {
        $sec.Add((Format-JDColor -Text (Get-JDIcon -Name 'user') -Color $th.Cloud) + ' ' + (Format-JDColor -Text $vr.Account -Color $th.Title))
    }
    if ($vr.ContextName) {
        $sec.Add('  ' + (Format-JDColor -Text 'team' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $vr.ContextName -Color $th.Value))
    }
    if ($vr.TotalDeploys -gt 0) {
        $sec.Add('  ' + (Format-JDColor -Text 'deploys' -Color $th.Subtle) + ' ' + (Format-JDColor -Text ('{0} recent' -f $vr.TotalDeploys) -Color $th.Value))
    }
    $currentName = $null
    if ($vr.CurrentProject) {
        $pj = Join-Path $Context.Cwd '.vercel/project.json'
        if (Test-Path -LiteralPath $pj) {
            try {
                $obj = Get-Content -LiteralPath $pj -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($obj.name) { $currentName = [string]$obj.name }
            } catch {}
        }
        if (-not $currentName) { $currentName = $vr.CurrentProject }
    }
    if ($vr.Projects -and $vr.Projects.Count -gt 0) {
        $ordered = @($vr.Projects.Keys)
        if ($currentName -and $ordered -contains $currentName) {
            $ordered = @($currentName) + @($ordered | Where-Object { $_ -ne $currentName })
        }
        foreach ($pname in $ordered) {
            $proj = $vr.Projects[$pname]
            $marker = if ($pname -eq $currentName) { ' ' + (Format-JDColor -Text '*' -Color $th.Accent) } else { '' }
            $sec.Add('  ' + (Format-JDColor -Text (Get-JDIcon -Name 'vercel') -Color $th.Cloud) + ' ' + (Format-JDColor -Text $pname -Color $th.Title) + $marker)
            $prod = $proj.Prod
            $prev = $proj.Preview
            $latest = $proj.Latest
            if ($prod) {
                $when = Get-JDTimeAgoShort -UnixMs ([long]$prod.CreatedAt)
                $sec.Add('    ' + (Format-JDColor -Text (Get-JDIcon -Name 'vercel_prod') -Color $th.Good) + ' prod ' + (Get-JDStateTag -State $prod.State -Theme $th) + ' ' + (Format-JDColor -Text $when -Color $th.Muted))
                $shortUrl = Get-JDShortVercelUrl -Url $prod.Url
                if ($shortUrl) { $sec.Add('      ' + (Format-JDColor -Text $shortUrl -Color $th.Muted)) }
            } else {
                $sec.Add('    ' + (Format-JDColor -Text (Get-JDIcon -Name 'vercel_prod') -Color $th.Muted) + ' prod ' + (Format-JDColor -Text 'none' -Color $th.Muted))
            }
            if ($prev) {
                $when = Get-JDTimeAgoShort -UnixMs ([long]$prev.CreatedAt)
                $sec.Add('    ' + (Format-JDColor -Text (Get-JDIcon -Name 'vercel_preview') -Color $th.Warn) + ' dev  ' + (Get-JDStateTag -State $prev.State -Theme $th) + ' ' + (Format-JDColor -Text $when -Color $th.Muted))
                $shortUrl = Get-JDShortVercelUrl -Url $prev.Url
                if ($shortUrl -and $shortUrl -ne (Get-JDShortVercelUrl -Url $prod.Url)) { $sec.Add('      ' + (Format-JDColor -Text $shortUrl -Color $th.Muted)) }
            } else {
                $sec.Add('    ' + (Format-JDColor -Text (Get-JDIcon -Name 'vercel_preview') -Color $th.Muted) + ' dev  ' + (Format-JDColor -Text 'none' -Color $th.Muted))
            }
            if ($latest -and $latest.CommitMsg) {
                $msg = ($latest.CommitMsg -replace "`r?`n", ' ' -replace '\s+', ' ').Trim()
                if ($msg.Length -gt 50) { $msg = $msg.Substring(0, 47) + '...' }
                $sec.Add('    ' + (Format-JDColor -Text 'msg' -Color $th.Subtle) + ' ' + (Format-JDColor -Text $msg -Color $th.Value))
            }
        }
    }
}
