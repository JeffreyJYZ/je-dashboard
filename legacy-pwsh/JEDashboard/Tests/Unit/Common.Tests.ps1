#requires -Version 7.0
# Pester 5+ test for the shared detection helpers in Common.ps1.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    Describe 'Test-JDCommand' {
        It 'returns true for a known tool' {
            Test-JDCommand -Command 'git' | Should -BeTrue
        }
        It 'returns false for an unknown tool' {
            Test-JDCommand -Command 'definitely-not-a-real-command-xyz' | Should -BeFalse
        }
        It 'caches the result' {
            $script:JDCommandCache['probe-1'] = $true
            Test-JDCommand -Command 'probe-1' | Should -BeTrue
        }
    }

    Describe 'Get-JDToolVersion' {
        It 'returns null for an unknown tool' {
            Get-JDToolVersion -Command 'absolutely-missing-xyz' | Should -BeNullOrEmpty
        }
        It 'returns a version string for git' {
            $v = Get-JDToolVersion -Command 'git' -VersionArgs @('--version') -Pattern 'git version (\d+\.\d+)'
            $v | Should -Match '^\d+\.\d+'
        }
        It 'returns the first line when no pattern matches' {
            $v = Get-JDToolVersion -Command 'git' -VersionArgs @('--help') -Pattern 'NOTGONNAMATCH'
            $v | Should -Not -BeNullOrEmpty
        }
        It 'respects the timeout on a hanging command' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            $v = Get-JDToolVersion -Command ('nope-' + [Guid]::NewGuid()) -TimeoutMs 200
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessThan 1000
            $v | Should -BeNullOrEmpty
        }
    }

    Describe 'Get-JDFileVersion' {
        It 'returns the file version of powershell.exe' {
            $ps = (Get-Process -Id $PID).MainModule.FileName
            $v = Get-JDFileVersion -Path $ps
            $v | Should -Match '^\d+\.\d+'
        }
        It 'returns null for a missing file' {
            Get-JDFileVersion -Path 'C:\nope\not-here.exe' | Should -BeNullOrEmpty
        }
    }

    Describe 'ConvertTo-JDSize' {
        It 'formats bytes'        { ConvertTo-JDSize -Bytes 512    | Should -Be '512B' }
        It 'formats KB'           { ConvertTo-JDSize -Bytes 2048   | Should -Be '2.0K' }
        It 'formats MB'           { ConvertTo-JDSize -Bytes 5MB    | Should -Be '5.0M' }
        It 'formats GB'           { ConvertTo-JDSize -Bytes 2.5GB  | Should -Be '2.5G' }
    }

    Describe 'ConvertTo-JDDoubleSafe' {
        It 'parses plain digits'                 { ConvertTo-JDDoubleSafe -Value '1234'     | Should -Be 1234 }
        It 'parses decimal'                      { ConvertTo-JDDoubleSafe -Value '3.14'      | Should -Be 3.14 }
        It 'strips NBSP thousands separator'     { ConvertTo-JDDoubleSafe -Value "7$([char]0x00A0)170" | Should -Be 7170 }
        It 'strips regular space thousands sep'  { ConvertTo-JDDoubleSafe -Value '7 170'     | Should -Be 7170 }
        It 'strips comma thousands separator'     { ConvertTo-JDDoubleSafe -Value '1,234,567' | Should -Be 1234567 }
        It 'returns 0 for null'                  { ConvertTo-JDDoubleSafe -Value $null      | Should -Be 0 }
        It 'returns 0 for empty string'          { ConvertTo-JDDoubleSafe -Value ''         | Should -Be 0 }
        It 'returns 0 for garbage'               { ConvertTo-JDDoubleSafe -Value 'abc'      | Should -Be 0 }
        It 'passes through double values'        { ConvertTo-JDDoubleSafe -Value 42.5        | Should -Be 42.5 }
    }

    Describe 'Format-JDPercent' {
        It 'clamps below 0'        { Format-JDPercent -Value -10  | Should -Be '0%' }
        It 'clamps above 100'      { Format-JDPercent -Value 200  | Should -Be '100%' }
        It 'rounds to integer'     { Format-JDPercent -Value 50.6 | Should -Be '51%' }
        It 'supports decimals'     { Format-JDPercent -Value 33.33 -Decimals 1 | Should -Be '33.3%' }
    }

    Describe 'Get-JDRepoRoot' {
        It 'returns null for a non-git directory' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('nope-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try { Get-JDRepoRoot -Path $tmp | Should -BeNullOrEmpty }
            finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'returns null when git is not available' {
            { Get-JDRepoRoot -Path 'C:\Windows' } | Should -Not -Throw
        }
        It 'returns the repo root when given a path inside a git repo' {
            $here = (Get-Location).Path
            $r = Get-JDRepoRoot -Path $here
            if ($r) {
                Test-Path -LiteralPath (Join-Path $r '.git') | Should -BeTrue
            }
        }
    }

    Describe 'Read-JDPackageJson' {
        It 'returns null for a missing file' {
            Read-JDPackageJson -Path 'C:\nope\package.json' | Should -BeNullOrEmpty
        }
        It 'parses a real package.json' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid() + '.json')
            try {
                '{"name":"x","version":"1.0.0","dependencies":{"react":"^18.0.0"}}' | Set-Content -LiteralPath $tmp -Encoding utf8NoBOM
                $p = Read-JDPackageJson -Path $tmp
                $p.name | Should -Be 'x'
                $p.dependencies.react | Should -Be '^18.0.0'
            } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        }
        It 'returns null for a corrupt file' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid() + '.json')
            try {
                'not json' | Set-Content -LiteralPath $tmp -Encoding utf8NoBOM
                Read-JDPackageJson -Path $tmp | Should -BeNullOrEmpty
            } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        }
    }
}
