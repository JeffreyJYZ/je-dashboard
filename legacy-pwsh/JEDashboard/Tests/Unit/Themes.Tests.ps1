#requires -Version 7.0
# Pester 5+ test for the theme system.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:ThemeNames = Get-JEDThemeNames
    $script:RequiredKeys = @(
        'Name','Foreground','Primary','Secondary','Accent','Muted','Border',
        'BorderAccent','Title','User','Host','Key','Value','Subtle','Good','Warn','Bad',
        'GitBranch','GitAhead','GitBehind','GitModified','GitStaged','GitUntracked','GitConflict',
        'CPU','RAM','Disk','GPU','Battery','Network','Language','Framework','Database','Cloud','Editor','Project'
    )

    Describe 'Get-JEDThemeNames' {
        It 'returns at least seven themes' {
            $script:ThemeNames.Count | Should -BeGreaterOrEqual 7
        }
        It 'contains every documented theme' {
            $script:ThemeNames | Should -Contain 'Ocean'
            $script:ThemeNames | Should -Contain 'Arctic'
            $script:ThemeNames | Should -Contain 'Vercel'
            $script:ThemeNames | Should -Contain 'Catppuccin'
            $script:ThemeNames | Should -Contain 'TokyoNight'
            $script:ThemeNames | Should -Contain 'Nord'
            $script:ThemeNames | Should -Contain 'Dracula'
        }
        It 'returns no duplicates' {
            ($script:ThemeNames | Sort-Object).Count | Should -Be ($script:ThemeNames | Sort-Object -Unique).Count
        }
    }

    Describe 'Get-JEDTheme' {
        It 'returns a hashtable for every built-in theme' -ForEach $script:ThemeNames {
            $th = Get-JEDTheme -Name $_
            $th | Should -BeOfType ([hashtable])
            $th.Name | Should -Be $_
        }
        It 'every theme contains the required colour slots' -ForEach $script:ThemeNames {
            $th = Get-JEDTheme -Name $_
            foreach ($slot in $script:RequiredKeys) {
                $th.ContainsKey($slot) | Should -BeTrue -Because "$_ should define slot $slot"
            }
        }
        It 'every colour value is a valid 6-digit hex code' -ForEach $script:ThemeNames {
            $th = Get-JEDTheme -Name $_
            foreach ($k in $th.Keys) {
                if ($k -eq 'Name') { continue }
                if ([string]::IsNullOrEmpty($th[$k])) { continue }
                $th[$k] | Should -Match '^#[0-9A-Fa-f]{6}$' -Because "$_.$k must be a hex colour"
            }
        }
        It 'returns the Ocean theme by default' {
            (Get-JEDTheme).Name | Should -Be 'Ocean'
        }
        It 'rejects unknown theme names' {
            { Get-JEDTheme -Name 'DefinitelyNotReal' } | Should -Throw
        }
    }
}
