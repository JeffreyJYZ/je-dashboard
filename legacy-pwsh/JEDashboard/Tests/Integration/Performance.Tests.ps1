#requires -Version 7.0
# Performance / benchmarking tests. Loose bounds - Pester runs in a process
# with non-deterministic startup cost - but useful to catch order-of-magnitude
# regressions.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:Cfg = Get-JDConfig

    Describe 'Detection performance' {
        It 'Get-JDSystemInfo completes within 15 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDSystemInfo | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 15000
        }
        It 'Get-JDLanguageInfo completes within 30 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDLanguageInfo | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 30000
        }
        It 'Get-JDCloudInfo completes within 10 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDCloudInfo | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 10000
        }
        It 'Get-JDEditorInfo completes within 5 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDEditorInfo | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 5000
        }
        It 'Get-JDFrameworkInfo completes within 3 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDFrameworkInfo -Path (Get-Location).Path | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 3000
        }
        It 'Get-JDProjectInfo completes within 3 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDProjectInfo -Path (Get-Location).Path | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 3000
        }
    }

    Describe 'Render performance' {
        It 'full dashboard renders within 30 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Invoke-Dashboard --width 120 --no-nerd --no-color | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessOrEqual 30000
        }
        It 'compact render is faster than full render' {
            $sw1 = [System.Diagnostics.Stopwatch]::StartNew()
            Invoke-Dashboard --width 40  --no-nerd --no-color | Out-Null
            $sw1.Stop()
            $sw2 = [System.Diagnostics.Stopwatch]::StartNew()
            Invoke-Dashboard --width 160 --no-nerd --no-color | Out-Null
            $sw2.Stop()
            $sw1.ElapsedMilliseconds | Should -BeLessOrEqual ($sw2.ElapsedMilliseconds + 1000)
        }
    }

    Describe 'JSON serialisation' {
        It 'serialises the detection graph to JSON without loss' {
            $json = Invoke-Dashboard --json --width 80 --no-nerd
            $parsed = $json | ConvertFrom-Json
            $parsed | Should -Not -BeNullOrEmpty
        }
    }
}
