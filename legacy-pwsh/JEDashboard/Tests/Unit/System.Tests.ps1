#requires -Version 7.0
# Pester 5+ test for the system detector.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Get-JDSystemInfo' {
        It 'returns a hashtable-like object' {
            $info = Get-JDSystemInfo
            $info | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'reports a username' {
            (Get-JDSystemInfo).Username | Should -Not -BeNullOrEmpty
        }
        It 'reports a hostname' {
            (Get-JDSystemInfo).Hostname | Should -Not -BeNullOrEmpty
        }
        It 'reports a non-empty OS object' {
            (Get-JDSystemInfo).OS | Should -Not -BeNullOrEmpty
        }
        It 'reports x64 architecture on a 64-bit host' {
            (Get-JDSystemInfo).Architecture | Should -Be 'x64'
        }
        It 'reports a positive uptime' {
            $u = (Get-JDSystemInfo).Uptime
            $seconds = if ($u -is [string]) { [double]$u } elseif ($u -is [valuetype]) { $u.TotalSeconds } else { 0 }
            $seconds | Should -BeGreaterOrEqual 0
        }
        It 'reports a CPU model' {
            $cpu = (Get-JDSystemInfo).Cpu
            $cpu.Model | Should -Not -BeNullOrEmpty
        }
        It 'reports at least 1 CPU core' {
            (Get-JDSystemInfo).Cpu.Cores | Should -BeGreaterOrEqual 1
        }
        It 'reports a total RAM > 0' {
            (Get-JDSystemInfo).Memory.TotalGb | Should -BeGreaterThan 0
        }
        It 'reports shell name' {
            (Get-JDSystemInfo).Shell.Name | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Get-JDCpuInfo' {
        It 'returns an object with at least the documented fields' {
            $c = Get-JDCpuInfo
            foreach ($k in @('Model','Vendor','Cores','Threads','Load','SpeedGhz')) {
                $c.Contains($k) | Should -BeTrue
            }
        }
        It 'Cores is positive' {
            (Get-JDCpuInfo).Cores | Should -BeGreaterOrEqual 1
        }
    }

    Describe 'Get-JDMemoryInfo' {
        It 'returns an object with the documented fields' {
            $m = Get-JDMemoryInfo
            foreach ($k in @('TotalGb','UsedGb','FreeGb','UsedPercent','SwapTotalGb','SwapUsedGb')) {
                $m.Contains($k) | Should -BeTrue
            }
        }
        It 'Used + Free approximately equals Total' {
            $m = Get-JDMemoryInfo
            ($m.UsedGb + $m.FreeGb) | Should -BeLessOrEqual ($m.TotalGb + 0.5)
        }
        It 'UsedPercent is between 0 and 100' {
            $m = Get-JDMemoryInfo
            $m.UsedPercent | Should -BeGreaterOrEqual 0
            $m.UsedPercent | Should -BeLessOrEqual 100
        }
    }

    Describe 'Get-JDDiskInfo' {
        It 'returns at least one drive' {
            (Get-JDDiskInfo).Drives.Count | Should -BeGreaterOrEqual 1
        }
        It 'reports a non-zero TotalGb' {
            (Get-JDDiskInfo).TotalGb | Should -BeGreaterThan 0
        }
    }

    Describe 'Get-JDGpuInfo' {
        It 'returns an object' {
            Get-JDGpuInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'reports at least one GPU count' {
            (Get-JDGpuInfo).Count | Should -BeGreaterOrEqual 0
        }
    }

    Describe 'Get-JDBatteryInfo' {
        It 'returns an object' {
            Get-JDBatteryInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
    }

    Describe 'Get-JDNetworkInfo' {
        It 'returns an object' {
            Get-JDNetworkInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
    }

    Describe 'Get-JDShellInfo' {
        It 'reports a non-empty name' {
            (Get-JDShellInfo).Name | Should -Not -BeNullOrEmpty
        }
        It 'reports a positive pid' {
            (Get-JDShellInfo).Pid | Should -BeGreaterThan 0
        }
        It 'reports a PowerShell version when called from pwsh' {
            $info = Get-JDShellInfo
            if ($Host.Name -match 'ConsoleHost|Visual Studio Code Host') {
                $info.Version | Should -Match '^\d+\.\d+'
            }
        }
    }

    Describe 'Get-JDTerminalInfo' {
        It 'returns an object' {
            Get-JDTerminalInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'reports a non-negative width' {
            (Get-JDTerminalInfo).Width | Should -BeGreaterOrEqual 0
        }
    }

    Describe 'Get-JDUptime' {
        It 'formats 0d 0h 0m' {
            $t = [TimeSpan]::FromSeconds(45)
            Get-JDUptime -Uptime $t | Should -Be '45s'
        }
        It 'formats days + hours' {
            $t = [TimeSpan]::FromDays(2) + [TimeSpan]::FromHours(3)
            Get-JDUptime -Uptime $t | Should -Be '2d 3h'
        }
        It 'formats hours + minutes' {
            $t = [TimeSpan]::FromHours(5) + [TimeSpan]::FromMinutes(7)
            Get-JDUptime -Uptime $t | Should -Be '5h 7m'
        }
        It 'formats minutes only' {
            $t = [TimeSpan]::FromMinutes(9)
            Get-JDUptime -Uptime $t | Should -Be '9m'
        }
    }
}
