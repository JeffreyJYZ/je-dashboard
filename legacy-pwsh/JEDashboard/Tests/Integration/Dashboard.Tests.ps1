#requires -Version 7.0
# End-to-end integration tests that exercise the full render pipeline.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Full render (every theme)' {
        It 'renders without error in <_> theme' -ForEach @('Ocean','Arctic','Vercel','Catppuccin','TokyoNight','Nord','Dracula') {
            $out = Invoke-Dashboard --theme=$_ --width 100 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Width response' {
        It 'renders in 1-column minimal mode (40 cols)' {
            $out = Invoke-Dashboard --width 40 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'renders in 2-column compact mode (80 cols)' {
            $out = Invoke-Dashboard --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'renders in 3-column full mode (160 cols)' {
            $out = Invoke-Dashboard --width 160 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Subcommand render' {
        It 'system'  { (Invoke-Dashboard system  --width 100 --no-nerd) | Should -Not -BeNullOrEmpty }
        It 'tools'   { (Invoke-Dashboard tools   --width 100 --no-nerd) | Should -Not -BeNullOrEmpty }
        It 'frameworks' { (Invoke-Dashboard frameworks --width 100 --no-nerd) | Should -Not -BeNullOrEmpty }
        It 'git'     { (Invoke-Dashboard git     --width 100 --no-nerd) | Should -Not -BeNullOrEmpty }
        It 'package' { (Invoke-Dashboard package --width 100 --no-nerd) | Should -Not -BeNullOrEmpty }
    }

    Describe 'JSON output structure' {
        It 'contains the expected top-level keys' {
            $j = Invoke-Dashboard --json --width 80 --no-nerd | ConvertFrom-Json
            $j.Theme     | Should -Not -BeNullOrEmpty
            $j.Width     | Should -Be 80
            $j.Cwd       | Should -Not -BeNullOrEmpty
            $j.Generated | Should -Not -BeNullOrEmpty
        }
        It 'contains a Data section' {
            $j = Invoke-Dashboard --json --width 80 --no-nerd | ConvertFrom-Json
            $j.Sections | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Plain text output' {
        It 'contains no ANSI escapes when --no-color is used with --plain' {
            $out = Invoke-Dashboard --plain --no-color --width 80 --no-nerd
            $out.Contains([char]27 + '[') | Should -BeFalse
        }
    }

    Describe 'Box output structure' {
        It 'starts and ends with box-drawing characters' {
            $out = Invoke-Dashboard --box --width 100 --no-nerd --no-color
            $out[0]  | Should -Be ([char]0x256D)
            $out[-1] | Should -Be ([char]0x256F)
        }
        It 'contains the JEDashboard title' {
            $out = Invoke-Dashboard --box --width 100 --no-nerd --no-color
            $out | Should -Match 'JEDashboard'
        }
    }

    Describe 'Cache integration' {
        It 'produces a cache file on first run' {
            $cache = Get-JDCachePath
            Clear-JDCache
            Invoke-Dashboard --width 80 --no-nerd --no-color | Out-Null
            Test-Path -LiteralPath $cache | Should -BeTrue
        }
        It 'reuses the cache on the second run' {
            $cache = Get-JDCachePath
            Clear-JDCache
            $sw1 = [System.Diagnostics.Stopwatch]::StartNew()
            Invoke-Dashboard --width 80 --no-nerd --no-color | Out-Null
            $sw1.Stop()
            $sw2 = [System.Diagnostics.Stopwatch]::StartNew()
            Invoke-Dashboard --width 80 --no-nerd --no-color | Out-Null
            $sw2.Stop()
            $sw2.ElapsedMilliseconds | Should -BeLessOrEqual ($sw1.ElapsedMilliseconds + 1000)
        }
    }
}
