#requires -Version 7.0
# Pester 5+ test for the PowerShell classes (JDContext, JDSection).

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'JDSection' {
        It 'starts with an empty lines collection' {
            $s = [JDSection]::new('id','Identity')
            $s.Lines.Count | Should -Be 0
        }
        It 'Add appends lines' {
            $s = [JDSection]::new('id','Identity')
            $s.Add('a'); $s.Add('b')
            $s.Lines.Count | Should -Be 2
            $s.Lines[0] | Should -Be 'a'
            $s.Lines[1] | Should -Be 'b'
        }
        It 'Add ignores null entries' {
            $s = [JDSection]::new('id','Identity')
            $s.Add($null)
            $s.Lines.Count | Should -Be 0
        }
    }

    Describe 'JDContext' {
        BeforeEach {
            $script:Theme = Get-JEDTheme -Name 'Ocean'
            $script:Cfg = Get-JDConfig
            $script:Ctx = [JDContext]::new($script:Cfg, $script:Theme, 120)
        }
        It 'stores config, theme, and width' {
            $script:Ctx.Config | Should -Be $script:Cfg
            $script:Ctx.Theme  | Should -Be $script:Theme
            $script:Ctx.Width  | Should -Be 120
        }
        It 'Section() returns the same instance on repeated calls' {
            $a = $script:Ctx.Section('A','A')
            $b = $script:Ctx.Section('A','A')
            [object]::ReferenceEquals($a, $b) | Should -BeTrue
        }
        It 'Section() creates new sections' {
            $script:Ctx.Section('X','X') | Should -Not -BeNullOrEmpty
        }
        It 'SetData / GetData round-trip' {
            $script:Ctx.SetData('foo', @{ x = 1 })
            ($script:Ctx.GetData('foo')).x | Should -Be 1
        }
        It 'GetData returns null for missing keys' {
            $script:Ctx.GetData('nope') | Should -BeNullOrEmpty
        }
        It 'Time() records elapsed milliseconds' {
            $script:Ctx.Time('t', { Start-Sleep -Milliseconds 30 })
            $script:Ctx.Timings['t'] | Should -BeGreaterOrEqual 25
        }
        It 'Warn() appends messages' {
            $script:Ctx.Warn('hello')
            $script:Ctx.Warn('world')
            $script:Ctx.Warnings.Count | Should -Be 2
            $script:Ctx.Warnings[0] | Should -Be 'hello'
        }
        It 'Time() handles exceptions and still records timing' {
            try {
                $script:Ctx.Time('boom', { throw 'x' })
            } catch {}
            $script:Ctx.Timings.ContainsKey('boom') | Should -BeTrue
        }
    }
}
