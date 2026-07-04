#requires -Version 7.0
# Pester 5+ test for the plugin system.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Add-JDPluginSection' {
        BeforeEach {
            $script:JDPluginSections.Clear()
        }
        It 'registers a section that is visible to Get-JDPluginSections' {
            Add-JDPluginSection -Name 'PesterPlugin' -Title 'Pester' -Producer { 'x' } -After 'Identity'
            (Get-JDPluginSections).ContainsKey('PesterPlugin') | Should -BeTrue
        }
        It 'overwrites an existing section with the same name' {
            Add-JDPluginSection -Name 'Dup' -Title 'A' -Producer { 'a' } -After 'Identity'
            Add-JDPluginSection -Name 'Dup' -Title 'B' -Producer { 'b' } -After 'Identity'
            (Get-JDPluginSections)['Dup'].Title | Should -Be 'B'
        }
        It 'tolerates an empty After list' {
            Add-JDPluginSection -Name 'NoAfter' -Title 'NA' -Producer { 'x' }
            (Get-JDPluginSections)['NoAfter'].After.Count | Should -Be 0
        }
    }

    Describe 'Initialize-JDPlugins' {
        It 'loads .ps1 files from a configured plugin directory' {
            $dir = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('jd-plugins-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            try {
                $script = @'
Add-JDPluginSection -Name TempPlugin -Title Temp -Producer { 'temp' } -After 'Identity'
'@
                Set-Content -LiteralPath (Join-Path $dir 'demo.ps1') -Value $script -Encoding utf8NoBOM
                $script:JDPluginLoaded = $false
                Initialize-JDPlugins -Config @{ PluginPaths = @($dir) }
                (Get-JDPluginSections).ContainsKey('TempPlugin') | Should -BeTrue
            } finally {
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        It 'warns but does not throw on a broken plugin' {
            $dir = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('jd-plugins-bad-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            try {
                Set-Content -LiteralPath (Join-Path $dir 'broken.ps1') -Value 'throw "boom"' -Encoding utf8NoBOM
                $script:JDPluginLoaded = $false
                { Initialize-JDPlugins -Config @{ PluginPaths = @($dir) } } | Should -Not -Throw
            } finally {
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        It 'is idempotent' {
            $script:JDPluginLoaded = $false
            Initialize-JDPlugins -Config @{ PluginPaths = @() }
            $first = $script:JDPluginLoaded
            Initialize-JDPlugins -Config @{ PluginPaths = @() }
            $script:JDPluginLoaded | Should -Be $first
        }
    }
}
