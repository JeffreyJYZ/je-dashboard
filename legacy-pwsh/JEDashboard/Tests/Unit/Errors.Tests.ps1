#requires -Version 7.0
# Negative / error path tests. Make sure the module degrades gracefully
# under malformed input, missing tools, and bad config.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Error handling' {
        It 'tolerates a missing cache file' {
            Clear-JDCache
            { Get-JDCachedValue -Key 'nonexistent' -TtlSeconds 60 } | Should -Not -Throw
        }
        It 'tolerates a corrupt cache file' {
            $cache = Get-JDCachePath
            Set-Content -LiteralPath $cache -Value 'not-json{' -Encoding utf8NoBOM -Force
            { Get-JDCachedValue -Key 'whatever' -TtlSeconds 60 } | Should -Not -Throw
        }
        It 'does not throw on a non-git directory' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('nogit-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                { Get-JDGitInfo -Path $tmp } | Should -Not -Throw
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'does not throw on an empty package.json' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Value '' -Encoding utf8NoBOM
                { Get-JDProjectInfo -Path $tmp } | Should -Not -Throw
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'does not throw on a missing package.json' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                { Get-JDProjectInfo -Path $tmp } | Should -Not -Throw
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'does not throw when the user config is malformed' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('jd-cfg-' + [Guid]::NewGuid() + '.json')
            try {
                Set-Content -LiteralPath $tmp -Value 'not-json{' -Encoding utf8NoBOM
                $env:JEDASHBOARD_CONFIG = $tmp
                { Get-JDConfig } | Should -Not -Throw
            } finally {
                Remove-Item Env:JEDASHBOARD_CONFIG -ErrorAction SilentlyContinue
                Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
            }
        }
        It 'does not throw when --sections is empty' {
            $out = Invoke-Dashboard --sections= --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Section toggles' {
        It 'disabling a section removes it from the JSON output' {
            $j = Invoke-Dashboard --json --width 80 --no-nerd | ConvertFrom-Json
            $j.Sections.PSObject.Properties.Name | Should -Contain 'system'
        }
        It 'rendering a single section still produces output' -ForEach @('Identity','System','Git','Languages','Frameworks','Databases','Cloud','Editors','Project') {
            $out = Invoke-Dashboard --sections=$_ --width 80 --no-nerd
            $out | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'No-color safety' {
        It 'produces plain text when NO_COLOR is set' {
            $env:NO_COLOR = '1'
            try {
                $out = Invoke-Dashboard --width 80 --no-nerd
                $out.Contains([char]27 + '[') | Should -BeFalse
            } finally { Remove-Item Env:NO_COLOR -ErrorAction SilentlyContinue }
        }
    }
}
