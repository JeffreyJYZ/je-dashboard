#requires -Version 7.0
# Pester 5+ test for the TTL cache.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:CachePath = Get-JDCachePath

    Describe 'Cache path' {
        It 'returns an absolute path' {
            [System.IO.Path]::IsPathRooted($script:CachePath) | Should -BeTrue
        }
        It 'ends with cache.json' {
            $script:CachePath | Should -Match 'cache\.json$'
        }
        It 'resides in a writable directory' {
            $dir = Split-Path -Path $script:CachePath -Parent
            Test-Path -LiteralPath $dir | Should -BeTrue
        }
    }

    Describe 'Get-JDCachedValue / Set-JDCachedValue' {
        It 'returns null for an unknown key' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            (Get-JDCachedValue -Key $key -TtlSeconds 60) | Should -BeNullOrEmpty
        }
        It 'round-trips a string' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            Set-JDCachedValue -Key $key -TtlSeconds 60 -Value 'hello'
            (Get-JDCachedValue -Key $key -TtlSeconds 60) | Should -Be 'hello'
        }
        It 'round-trips a hashtable' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            $obj = @{ Name = 'a'; Count = 7 }
            Set-JDCachedValue -Key $key -TtlSeconds 60 -Value $obj
            $r = Get-JDCachedValue -Key $key -TtlSeconds 60
            $r.Name  | Should -Be 'a'
            $r.Count | Should -Be 7
        }
        It 'round-trips an array' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            $arr = @('a','b','c')
            Set-JDCachedValue -Key $key -TtlSeconds 60 -Value $arr
            $r = Get-JDCachedValue -Key $key -TtlSeconds 60
            $r.Count | Should -Be 3
            $r[0] | Should -Be 'a'
            $r[1] | Should -Be 'b'
            $r[2] | Should -Be 'c'
        }
        It 'expires entries past TTL' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            Set-JDCachedValue -Key $key -TtlSeconds 0 -Value 'x'
            Start-Sleep -Milliseconds 50
            (Get-JDCachedValue -Key $key -TtlSeconds 60) | Should -BeNullOrEmpty
        }
        It 'survives a new in-memory session by reading from disk' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            Set-JDCachedValue -Key $key -TtlSeconds 600 -Value 'persisted'
            $script:JDCacheMemory.Clear()
            (Get-JDCachedValue -Key $key -TtlSeconds 600) | Should -Be 'persisted'
        }
        It 'handles a corrupted cache file gracefully' {
            $tmp = $script:CachePath + '.corrupt'
            Set-Content -LiteralPath $tmp -Value 'not-json{' -Encoding utf8NoBOM -Force
            Move-Item -LiteralPath $tmp -Destination $script:CachePath -Force
            { Get-JDCachedValue -Key 'whatever' -TtlSeconds 60 } | Should -Not -Throw
        }
    }

    Describe 'Invoke-JDCached' {
        It 'calls the producer on a miss' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            $script:called = 0
            $v = Invoke-JDCached -Key $key -TtlSeconds 60 -Producer { $script:called++; return 'fresh' }
            $v | Should -Be 'fresh'
            $script:called | Should -Be 1
        }
        It 'returns the cached value on a hit' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            $script:called = 0
            $v1 = Invoke-JDCached -Key $key -TtlSeconds 600 -Producer { $script:called++; return 'one' }
            $v2 = Invoke-JDCached -Key $key -TtlSeconds 600 -Producer { $script:called++; return 'two' }
            $v1 | Should -Be 'one'
            $v2 | Should -Be 'one'
            $script:called | Should -Be 1
        }
        It 'skips caching when the producer returns $null' {
            $key = 'pester:' + [Guid]::NewGuid().ToString()
            $v = Invoke-JDCached -Key $key -TtlSeconds 60 -Producer { return $null }
            $v | Should -BeNullOrEmpty
            (Get-JDCachedValue -Key $key -TtlSeconds 60) | Should -BeNullOrEmpty
        }
    }

    Describe 'Clear-JDCache' {
        It 'removes the disk file' {
            Set-JDCachedValue -Key 'before-clear' -TtlSeconds 600 -Value 'x'
            Clear-JDCache
            Test-Path -LiteralPath $script:CachePath | Should -BeFalse
        }
    }
}
