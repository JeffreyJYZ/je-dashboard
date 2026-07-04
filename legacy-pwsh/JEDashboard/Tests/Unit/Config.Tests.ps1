#requires -Version 7.0
# Pester 5+ test for the configuration system.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Get-JDDefaultConfig' {
        It 'returns a hashtable' {
            $cfg = Get-JDDefaultConfig
            $cfg | Should -BeOfType ([hashtable])
        }
        It 'has the expected top-level keys' {
            $cfg = Get-JDDefaultConfig
            foreach ($k in @('Theme','Mode','Width','ShowIcons','UseNerdFont','NoColor','CacheTtl','OutputFormat','Sections','SectionsOrder','Layout','Plugins','PluginPaths','UpdateCheck','Version')) {
                $cfg.ContainsKey($k) | Should -BeTrue
            }
        }
        It 'lists every supported section in Sections' {
            $cfg = Get-JDDefaultConfig
            foreach ($s in @('System','Identity','Git','Languages','Frameworks','Databases','Cloud','Editors','Project')) {
                $cfg.Sections.ContainsKey($s) | Should -BeTrue
            }
        }
        It 'returns a fresh copy every call' {
            $a = Get-JDDefaultConfig
            $b = Get-JDDefaultConfig
            $a.Theme = 'changed'
            $b.Theme | Should -Not -Be 'changed'
        }
    }

    Describe 'Merge-JDConfig' {
        It 'overrides a top-level key' {
            $base = Get-JDDefaultConfig
            $r = Merge-JDConfig -Base $base -Overlay @{ Theme = 'TokyoNight' }
            $r.Theme | Should -Be 'TokyoNight'
        }
        It 'merges nested hashtables deeply' {
            $base = Get-JDDefaultConfig
            $r = Merge-JDConfig -Base $base -Overlay @{ Sections = @{ Languages = $false; New = $true } }
            $r.Sections.Languages | Should -BeFalse
            $r.Sections.System    | Should -Be $true
        }
        It 'preserves base keys not in overlay' {
            $base = Get-JDDefaultConfig
            $r = Merge-JDConfig -Base $base -Overlay @{ Theme = 'Nord' }
            $r.OutputFormat | Should -Be $base.OutputFormat
        }
        It 'tolerates a null overlay' {
            $base = Get-JDDefaultConfig
            $r = Merge-JDConfig -Base $base -Overlay $null
            $r.Theme | Should -Be $base.Theme
        }
    }

    Describe 'Get-JDConfig' {
        It 'returns a usable config' {
            $cfg = Get-JDConfig
            $cfg.Theme | Should -Not -BeNullOrEmpty
        }
        It 'overlays env-supplied user config' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('jedashboard-cfg-' + [Guid]::NewGuid() + '.json')
            try {
                Set-Content -LiteralPath $tmp -Value '{"Theme":"Nord","Sections":{"Languages":false}}' -Encoding utf8NoBOM
                $env:JEDASHBOARD_CONFIG = $tmp
                $cfg = Get-JDConfig
                $cfg.Theme | Should -Be 'Nord'
                $cfg.Sections.Languages | Should -BeFalse
            } finally {
                Remove-Item Env:JEDASHBOARD_CONFIG -ErrorAction SilentlyContinue
                Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Describe 'Get-JDUserConfigPath' {
        It 'returns a non-empty path' {
            Get-JDUserConfigPath | Should -Not -BeNullOrEmpty
        }
        It 'honours the JEDASHBOARD_CONFIG env variable' {
            $env:JEDASHBOARD_CONFIG = 'X:\custom.json'
            try { Get-JDUserConfigPath | Should -Be 'X:\custom.json' }
            finally { Remove-Item Env:JEDASHBOARD_CONFIG }
        }
    }
}
