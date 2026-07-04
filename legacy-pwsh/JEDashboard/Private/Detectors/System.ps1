# System.ps1 - detect host hardware, OS, shell, network, battery and so on.
# Cached aggressively because most of this data changes slowly.

Set-StrictMode -Version Latest

function Get-JDSystemInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return Invoke-JDCached -Key 'system.info' -TtlSeconds 300 -Producer {
        $now = Get-Date
        $tz  = [System.TimeZoneInfo]::Local
        $info = [ordered]@{
            Username       = $env:USERNAME
            UserDomain     = $env:USERDOMAIN
            Hostname       = [System.Net.Dns]::GetHostName()
            OS             = [ordered]@{
                Version    = ([System.Environment]::OSVersion).Version
                Platform   = ([System.Environment]::OSVersion).Platform
                ServicePack = ([System.Environment]::OSVersion).ServicePack
            }
            Edition        = $null
            Build          = $null
            DisplayVersion = $null
            Architecture   = [System.Environment]::Is64BitOperatingSystem ? 'x64' : 'x86'
            ProcessArch    = [System.Environment]::Is64BitProcess ? 'x64' : 'x86'
            Uptime         = '{0:N0}' -f ([long]((Get-Date) - [System.Diagnostics.Process]::GetCurrentProcess().StartTime).TotalSeconds)
            BootTime       = [System.Diagnostics.Process]::GetCurrentProcess().StartTime.ToString('o')
            CurrentTime    = $now.ToString('o')
            Timezone       = [ordered]@{ Id = $tz.Id; DisplayName = $tz.DisplayName; UtcOffsetMinutes = [int]$tz.BaseUtcOffset.TotalMinutes }
            Cpu            = Get-JDCpuInfo
            Memory         = Get-JDMemoryInfo
            Disk           = Get-JDDiskInfo
            Gpu            = Get-JDGpuInfo
            Battery        = Get-JDBatteryInfo
            Network        = Get-JDNetworkInfo
            Shell          = Get-JDShellInfo
            Terminal       = Get-JDTerminalInfo
            PowerPlan      = Get-JDPowerPlan
        }
        $win = Get-JDWindowsEdition
        if ($win) {
            $info.Edition        = $win.Edition
            $info.Build          = $win.Build
            $info.DisplayVersion = $win.DisplayVersion
        }
        return $info
    }
}

function Get-JDWindowsEdition {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    try {
        $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        if (Test-Path -LiteralPath $key) {
            $props = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
            return @{
                Edition        = $props.ProductName
                Build          = $props.CurrentBuildNumber
                DisplayVersion = $props.DisplayVersion
            }
        }
    } catch {}
    return $null
}

function Get-JDCpuInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Model    = $null
        Vendor   = $null
        Cores    = [Environment]::ProcessorCount
        Threads  = [Environment]::ProcessorCount
        Load     = 0
        SpeedGhz = $null
    }
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cpu) {
            $info.Model    = ($cpu.Name -replace '\s+', ' ').Trim()
            $info.Vendor   = $cpu.Manufacturer
            $info.Cores    = [int]$cpu.NumberOfCores
            $info.Threads  = [int]$cpu.NumberOfLogicalProcessors
            $info.SpeedGhz = [Math]::Round([double]$cpu.MaxClockSpeed / 1000, 2)
        }
    } catch {}
    try {
        $load = (Get-CimInstance -ClassName Win32_Processor -ErrorAction SilentlyContinue | Measure-Object -Property LoadPercentage -Average).Average
        if ($load) { $info.Load = [Math]::Round([double]$load, 0) }
    } catch {}
    return $info
}

function Get-JDMemoryInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        TotalGb     = 0
        UsedGb      = 0
        FreeGb      = 0
        UsedPercent = 0
        SwapTotalGb = 0
        SwapUsedGb  = 0
    }
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
        if ($os) {
            $total = [double]$os.TotalVisibleMemorySize / 1MB
            $free  = [double]$os.FreePhysicalMemory / 1MB
            $info.TotalGb = [Math]::Round($total, 2)
            $info.FreeGb  = [Math]::Round($free, 2)
            $info.UsedGb  = [Math]::Round($total - $free, 2)
            $info.UsedPercent = if ($total -gt 0) { [Math]::Round((($total - $free) / $total) * 100, 0) } else { 0 }
            $info.SwapTotalGb = [Math]::Round([double]$os.TotalVirtualMemorySize / 1MB, 2)
            $info.SwapUsedGb  = [Math]::Round(([double]$os.TotalVirtualMemorySize - [double]$os.FreeVirtualMemory) / 1MB, 2)
        }
    } catch {}
    return $info
}

function Get-JDDiskInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Drives = @()
        TotalGb = 0
        UsedGb  = 0
        FreeGb  = 0
        UsedPercent = 0
    }
    try {
        $drives = Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue
        $list = foreach ($d in $drives) {
            $size = [double]$d.Size
            $free = [double]$d.FreeSpace
            $used = $size - $free
            $pct  = if ($size -gt 0) { [Math]::Round(($used / $size) * 100, 0) } else { 0 }
            [pscustomobject]@{
                DeviceId   = $d.DeviceID
                Label      = $d.VolumeName
                FileSystem = $d.FileSystem
                TotalGb    = [Math]::Round($size / 1GB, 1)
                UsedGb     = [Math]::Round($used / 1GB, 1)
                FreeGb     = [Math]::Round($free / 1GB, 1)
                UsedPercent= $pct
            }
        }
        $info.Drives = @($list)
        $sysDrive = $list | Where-Object { $_.DeviceId -eq $env:SystemDrive } | Select-Object -First 1
        if (-not $sysDrive -and $list.Count -gt 0) { $sysDrive = $list[0] }
        if ($sysDrive) {
            $info.TotalGb = $sysDrive.TotalGb
            $info.UsedGb  = $sysDrive.UsedGb
            $info.FreeGb  = $sysDrive.FreeGb
            $info.UsedPercent = $sysDrive.UsedPercent
        }
    } catch {}
    return $info
}

function Get-JDGpuInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Model    = $null
        Vendor   = $null
        Driver   = $null
        VramGb   = 0
        Count    = 0
    }
    try {
        $gpus = Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue
        if ($gpus) {
            $primary = $gpus | Select-Object -First 1
            $info.Model  = ($primary.Name -replace '\s+', ' ').Trim()
            $info.Vendor = $primary.AdapterCompatibility
            $info.Driver = $primary.DriverVersion
            $info.VramGb = [Math]::Round([double]$primary.AdapterRAM / 1GB, 1)
            $info.Count  = $gpus.Count
        }
    } catch {}
    return $info
}

function Get-JDBatteryInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Present   = $false
        Percent   = 0
        Status    = $null
        TimeLeft  = $null
    }
    try {
        $b = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($b) {
            $info.Present  = $true
            $info.Percent  = [int]$b.EstimatedChargeRemaining
            $info.Status   = switch ([int]$b.BatteryStatus) {
                1 { 'Discharging' }
                2 { 'AC' }
                3 { 'Fully Charged' }
                4 { 'Low' }
                5 { 'Critical' }
                6 { 'Charging' }
                7 { 'Charging High' }
                8 { 'Charging Low' }
                9 { 'Charging Critical' }
                10 { 'Undefined' }
                11 { 'Partially Charged' }
                default { 'Unknown' }
            }
        }
    } catch {}
    return $info
}

function Get-JDNetworkInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Connected = $false
        Adapter   = $null
        Ssid      = $null
        Type      = $null
        SpeedMbps = 0
        PublicIp  = $null
    }
    try {
        $adapters = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }
        $primary = $adapters | Sort-Object -Property ifIndex | Select-Object -First 1
        if ($primary) {
            $info.Connected = $true
            $info.Adapter   = $primary.Name
            $info.SpeedMbps = [Math]::Round([double]$primary.LinkSpeed / 1MB, 0)
            if ($primary.PhysicalMediaType -match '802\.11') {
                $info.Type = 'Wi-Fi'
                try {
                    $profile = netsh wlan show interfaces 2>$null |
                        Select-String -Pattern '^\s*SSID\s*:\s*(.+)$' |
                        ForEach-Object { $_.Matches[0].Groups[1].Value.Trim() } |
                        Select-Object -First 1
                    if ($profile) { $info.Ssid = $profile }
                } catch {}
            } elseif ($primary.PhysicalMediaType -match 'Native 802\.3|802\.3') {
                $info.Type = 'Ethernet'
            } else {
                $info.Type = $primary.InterfaceDescription
            }
        }
    } catch {}
    return $info
}

function Get-JDShellInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Name    = 'unknown'
        Version = $null
        Pid     = $PID
    }
    $procName = (Get-Process -Id $PID -ErrorAction SilentlyContinue).ProcessName
    switch -Regex ($procName) {
        'pwsh|powershell' {
            $info.Name = 'PowerShell'
            $info.Version = $PSVersionTable.PSVersion.ToString()
        }
        'cmd'            { $info.Name = 'cmd' }
        'bash'           { $info.Name = 'bash'; try { $info.Version = (& bash --version | Select-Object -First 1) -replace '^GNU bash, version ', '' } catch {} }
        'zsh'            { $info.Name = 'zsh' }
        'fish'           { $info.Name = 'fish' }
        'nu'             { $info.Name = 'nushell' }
        'wsl'            { $info.Name = 'wsl' }
        'WindowsTerminal' {
            $info.Name = 'Windows Terminal (host)'
        }
        default { $info.Name = $procName }
    }
    return $info
}

function Get-JDTerminalInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    $info = [ordered]@{
        Type           = $null
        Host           = $null
        Width          = 0
        Height         = 0
        SupportsAnsi   = $true
        SupportsTrueColor = $true
    }
    try {
        $info.Width  = [Console]::WindowWidth
        $info.Height = [Console]::WindowHeight
    } catch {}
    if ($env:WT_SESSION) {
        $info.Type = 'Windows Terminal'
        $info.Host = $env:WT_SESSION.Substring(0, [Math]::Min(12, $env:WT_SESSION.Length))
    } elseif ($env:TERM_PROGRAM) {
        $info.Type = $env:TERM_PROGRAM
    } elseif ($env:TERM) {
        $info.Type = $env:TERM
    } else {
        $info.Type = 'conhost'
    }
    if ($env:ConEmuTask) { $info.Type = 'ConEmu' }
    if ($env:ALACRITTY_WINDOW_ID) { $info.Type = 'Alacritty' }
    if ($env:TMUX) { $info.Type = 'tmux:' + $info.Type }
    return $info
}

function Get-JDPowerPlan {
    [CmdletBinding()]
    [OutputType([string])]
    param()
    try {
        $plan = (powercfg /getactivescheme 2>$null) -split ':'
        if ($plan.Count -ge 2) { return $plan[1].Trim() }
    } catch {}
    return $null
}

function Get-JDUptime {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][object]$Uptime)
    if ($Uptime -isnot [System.TimeSpan]) {
        if ($Uptime -and $Uptime.PSObject.Properties['Ticks']) {
            try { $Uptime = [System.TimeSpan]::FromTicks([long]$Uptime.Ticks) }
            catch { return '' }
        } else {
            return ''
        }
    }
    $parts = @()
    if ($Uptime.Days -gt 0)    { $parts += ("{0}d" -f $Uptime.Days) }
    if ($Uptime.Hours -gt 0)   { $parts += ("{0}h" -f $Uptime.Hours) }
    if ($Uptime.Minutes -gt 0) { $parts += ("{0}m" -f $Uptime.Minutes) }
    if ($parts.Count -eq 0)    { return "{0}s" -f $Uptime.Seconds }
    return ($parts -join ' ')
}
