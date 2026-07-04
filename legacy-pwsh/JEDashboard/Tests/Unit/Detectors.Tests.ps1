#requires -Version 7.0
# Pester 5+ test for the git, languages, frameworks, databases, cloud, and
# project detectors.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:ProjectPath = (Get-Location).Path

    Describe 'Get-JDGitInfo' {
        It 'returns a hashtable-like object' {
            Get-JDGitInfo -Path $script:ProjectPath | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'reports IsRepo=false for a non-git directory' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('nope-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                (Get-JDGitInfo -Path $tmp).IsRepo | Should -BeFalse
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'returns all documented fields when in a repo' {
            $r = Get-JDGitInfo -Path $script:ProjectPath
            if ($r.IsRepo) {
                foreach ($k in @('Branch','Ahead','Behind','Staged','Modified','Untracked','Conflicted','StashCount','LatestHash','LatestShort','LatestSubject','LatestAge','RemoteUrl','SizeBytes')) {
                    $r.Contains($k) | Should -BeTrue
                }
            } else {
                Set-ItResult -Skipped -Because 'cwd is not a git repository'
            }
        }
        It 'reports a non-negative Ahead when in a repo' {
            $r = Get-JDGitInfo -Path $script:ProjectPath
            if ($r.IsRepo) {
                $r.Ahead  | Should -BeGreaterOrEqual 0
                $r.Behind | Should -BeGreaterOrEqual 0
            }
        }
    }

    Describe 'Get-JDLanguageInfo' {
        It 'returns a hashtable-like object' {
            Get-JDLanguageInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'reports the documented slot count' {
            $info = Get-JDLanguageInfo
            $info.Count | Should -BeGreaterOrEqual 20
        }
        It 'completes within 5 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDLanguageInfo | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessThan 5000
        }
    }

    Describe 'Get-JDFrameworkInfo' {
        It 'returns a hashtable-like object' {
            Get-JDFrameworkInfo -Path $script:ProjectPath | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'exposes the documented groups' {
            $r = Get-JDFrameworkInfo -Path $script:ProjectPath
            foreach ($k in @('Frontend','Desktop','Backend','Meta','Css','Other','Raw')) {
                $r.Contains($k) | Should -BeTrue
            }
        }
        It 'detects frameworks from a real package.json' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('fw-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                @'
{
  "name": "demo",
  "dependencies": { "next": "15.0.0", "react": "19.0.0" },
  "devDependencies": { "tailwindcss": "4.0.0" }
}
'@ | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding utf8NoBOM
                $r = Get-JDFrameworkInfo -Path $tmp
                $r.Frontend | Should -Contain 'next'
                $r.Frontend | Should -Contain 'react'
                $r.Css      | Should -Contain 'tailwindcss'
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'detects Rust projects' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('fw-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                @'
[package]
name = "demo"
edition = "2021"
'@ | Set-Content -LiteralPath (Join-Path $tmp 'Cargo.toml') -Encoding utf8NoBOM
                $r = Get-JDFrameworkInfo -Path $tmp
                $r.Other | Should -Contain 'rust'
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'detects Go projects' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('fw-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                'module example.com/foo' | Set-Content -LiteralPath (Join-Path $tmp 'go.mod') -Encoding utf8NoBOM
                $r = Get-JDFrameworkInfo -Path $tmp
                $r.Other | Should -Contain 'go'
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    Describe 'Get-JDProjectInfo' {
        It 'returns a hashtable-like object' {
            Get-JDProjectInfo -Path $script:ProjectPath | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'returns a Cargo hashtable when Cargo.toml exists' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                @'
[package]
name = "demo"
version = "0.1.0"
edition = "2021"
'@ | Set-Content -LiteralPath (Join-Path $tmp 'Cargo.toml') -Encoding utf8NoBOM
                $p = Get-JDProjectInfo -Path $tmp
                $p.Cargo.Name    | Should -Be 'demo'
                $p.Cargo.Edition | Should -Be '2021'
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'returns a Go hashtable when go.mod exists' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                @'
module example.com/foo
go 1.23
'@ | Set-Content -LiteralPath (Join-Path $tmp 'go.mod') -Encoding utf8NoBOM
                $p = Get-JDProjectInfo -Path $tmp
                $p.Go.Module | Should -Be 'example.com/foo'
                $p.Go.Go     | Should -Be '1.23'
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        It 'parses a real package.json' {
            $tmp = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('pj-' + [Guid]::NewGuid())
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                @'
{
  "name": "demo",
  "version": "0.1.0",
  "scripts": { "build": "tsc", "test": "vitest" },
  "dependencies": { "react": "19.0.0" },
  "devDependencies": { "typescript": "5.6.0" }
}
'@ | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding utf8NoBOM
                'lock' | Set-Content -LiteralPath (Join-Path $tmp 'pnpm-lock.yaml') -Encoding utf8NoBOM
                $p = Get-JDProjectInfo -Path $tmp
                $p.Package.Name             | Should -Be 'demo'
                $p.Package.PackageManager   | Should -Be 'pnpm'
                $p.Package.ScriptsCount     | Should -Be 2
                $p.Package.DependencyCount  | Should -Be 1
                $p.Package.DevDependencyCount | Should -Be 1
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    Describe 'Get-JDDatabaseInfo' {
        It 'returns a hashtable-like object' {
            Get-JDDatabaseInfo -Path $script:ProjectPath | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'exposes Found and Versions' {
            $r = Get-JDDatabaseInfo -Path $script:ProjectPath
            $r.Contains('Found')    | Should -BeTrue
            $r.Contains('Versions') | Should -BeTrue
        }
    }

    Describe 'Get-JDCloudInfo' {
        It 'returns a hashtable-like object' {
            Get-JDCloudInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
    }

    Describe 'Get-JDEditorInfo' {
        It 'returns a hashtable-like object' {
            Get-JDEditorInfo | Should -BeOfType ([System.Collections.Specialized.OrderedDictionary])
        }
        It 'completes within 5 seconds' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Get-JDEditorInfo | Out-Null
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessThan 5000
        }
        It 'does not hang on GUI editors' {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            $r = Get-JDEditorInfo
            $sw.Stop()
            $sw.ElapsedMilliseconds | Should -BeLessThan 5000
            $r | Should -Not -BeNullOrEmpty
        }
    }
}
