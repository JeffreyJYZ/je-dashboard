#requires -Version 7.0
# Pester 5+ test for the public commands and the section writers.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Show-JDDashboardHelp' {
        It 'returns a string containing USAGE' {
            $h = Show-JDDashboardHelp
            $h | Should -Match 'USAGE'
        }
        It 'documents every subcommand' {
            $h = Show-JDDashboardHelp
            foreach ($cmd in 'system','tools','frameworks','git','package','doctor','update','config','clear','version') {
                $h | Should -Match "inf\s+$cmd" -Because 'help should document inf $cmd'
            }
        }
        It 'documents every flag' {
            $h = Show-JDDashboardHelp
            foreach ($f in '--theme=','--mode=','--width=','--json','--plain','--box','--export','--benchmark','--no-color','--no-icons') {
                $h | Should -Match ([regex]::Escape($f))
            }
        }
    }

    Describe 'Show-JDDashboardVersion' {
        It 'contains the word JEDashboard' {
            Show-JDDashboardVersion | Should -Match 'JEDashboard'
        }
    }

    Describe 'Show-JDConfig' {
        It 'returns a JSON string' {
            $c = Show-JDConfig
            { $c | ConvertFrom-Json -ErrorAction Stop } | Should -Not -Throw
        }
    }

    Describe 'Invoke-Dashboard (subcommand routing)' {
        It 'runs without arguments' {
            $out = Invoke-Dashboard --width 80 --no-nerd --sections=Identity
            $out | Should -Not -BeNullOrEmpty
        }
        It 'runs the system subcommand' {
            $out = Invoke-Dashboard system --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'runs the tools subcommand' {
            $out = Invoke-Dashboard tools --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'runs the frameworks subcommand' {
            $out = Invoke-Dashboard frameworks --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'runs the git subcommand' {
            $out = Invoke-Dashboard git --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'runs the package subcommand' {
            $out = Invoke-Dashboard package --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'runs the doctor subcommand' {
            $out = Invoke-Dashboard doctor
            $out | Should -Match 'Doctor'
        }
        It 'runs the help subcommand' {
            $out = Invoke-Dashboard help
            $out | Should -Match 'USAGE'
        }
        It 'runs the version subcommand' {
            $out = Invoke-Dashboard version
            $out | Should -Match 'JEDashboard'
        }
        It 'runs the config subcommand' {
            $out = Invoke-Dashboard config
            { $out | ConvertFrom-Json } | Should -Not -Throw
        }
        It 'runs the clear subcommand' {
            $out = Invoke-Dashboard clear
            $out | Should -Match 'cleared'
        }
        It 'falls back to help for an unknown subcommand' {
            $out = Invoke-Dashboard does-not-exist --width 80 --no-nerd
            $out | Should -Match 'USAGE'
        }
    }

    Describe 'Invoke-Dashboard (flags)' {
        It 'honours --theme=' {
            $out = Invoke-Dashboard --theme=TokyoNight --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --mode=' {
            $out = Invoke-Dashboard --mode=Compact --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --width=' {
            $out = Invoke-Dashboard --width=160 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --sections=' {
            $out = Invoke-Dashboard --sections=Identity,System --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --json' {
            $out = Invoke-Dashboard --json --width 80 --no-nerd
            { $out | ConvertFrom-Json -ErrorAction Stop } | Should -Not -Throw
        }
        It 'honours --plain' {
            $out = Invoke-Dashboard --plain --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --box' {
            $out = Invoke-Dashboard --box --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --no-color' {
            $out = Invoke-Dashboard --no-color --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
            $out.Contains([char]27 + '[') | Should -BeFalse
        }
        It 'honours --no-icons' {
            $out = Invoke-Dashboard --no-icons --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --no-nerd' {
            $out = Invoke-Dashboard --no-nerd --width 80
            $out | Should -Not -BeNullOrEmpty
        }
        It 'honours --help' {
            $out = Invoke-Dashboard --help
            $out | Should -Match 'USAGE'
        }
        It 'honours --version' {
            $out = Invoke-Dashboard --version
            $out | Should -Match 'JEDashboard'
        }
    }

    Describe 'Invoke-Dashboard (export mode)' {
        It 'writes a jedashboard-export.json file' {
            $cwd = (Get-Location).Path
            try {
                $out = Invoke-Dashboard --export --width 80 --no-nerd
                $out | Should -Match 'Exported'
                $export = Join-Path -Path $cwd -ChildPath 'jedashboard-export.json'
                Test-Path -LiteralPath $export | Should -BeTrue
                $content = Get-Content -LiteralPath $export -Raw | ConvertFrom-Json
                $content.Theme | Should -Not -BeNullOrEmpty
            } finally {
                Remove-Item -LiteralPath (Join-Path -Path $cwd -ChildPath 'jedashboard-export.json') -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Describe 'Invoke-Dashboard (benchmark mode)' {
        It 'prints timings to the host' {
            $out = Invoke-Dashboard --benchmark --width 80 --no-nerd 6>&1
            $joined = [string]::Join([Environment]::NewLine, $out)
            $joined | Should -Match 'total'
        }
    }

    Describe 'Section writers' {
        BeforeEach {
            $script:Theme = Get-JEDTheme -Name 'Ocean'
            $script:Cfg = Get-JDConfig
            $script:Ctx = [JDContext]::new($script:Cfg, $script:Theme, 120)
            $script:Ctx.SetData('system',   (Get-JDSystemInfo))
            $script:Ctx.SetData('git',      (Get-JDGitInfo -Path (Get-Location).Path))
            $script:Ctx.SetData('languages',(Get-JDLanguageInfo))
            $script:Ctx.SetData('frameworks',(Get-JDFrameworkInfo -Path (Get-Location).Path))
            $script:Ctx.SetData('databases',(Get-JDDatabaseInfo -Path (Get-Location).Path))
            $script:Ctx.SetData('cloud',    (Get-JDCloudInfo))
            $script:Ctx.SetData('editors',  (Get-JDEditorInfo))
            $script:Ctx.SetData('project',  (Get-JDProjectInfo -Path (Get-Location).Path))
        }
        It 'Write-JDIdentitySection adds lines' {
            Write-JDIdentitySection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Identity') | Should -BeTrue
        }
        It 'Write-JDSystemSection adds lines' {
            Write-JDSystemSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('System') | Should -BeTrue
        }
        It 'Write-JDGitSection adds lines' {
            Write-JDGitSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Git') | Should -BeTrue
        }
        It 'Write-JDLanguagesSection adds lines when languages exist' {
            Write-JDLanguagesSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Languages') | Should -BeTrue
        }
        It 'Write-JDFrameworksSection adds lines' {
            Write-JDFrameworksSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Frameworks') | Should -BeTrue
        }
        It 'Write-JDDatabasesSection adds lines' {
            Write-JDDatabasesSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Databases') | Should -BeTrue
        }
        It 'Write-JDCloudSection adds lines' {
            Write-JDCloudSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Cloud') | Should -BeTrue
        }
        It 'Write-JDEditorsSection adds lines' {
            Write-JDEditorsSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Editors') | Should -BeTrue
        }
        It 'Write-JDProjectSection adds lines' {
            Write-JDProjectSection -Context $script:Ctx
            $script:Ctx.Sections.ContainsKey('Project') | Should -BeTrue
        }
        It 'Write-JDGitSection is safe in a non-git directory' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('nogit-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                $ctx2 = [JDContext]::new($script:Cfg, $script:Theme, 120)
                $ctx2.SetData('git', (Get-JDGitInfo -Path $tmp))
                Write-JDGitSection -Context $ctx2
                $ctx2.Sections['Git'].Lines.Count | Should -BeGreaterThan 0
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
