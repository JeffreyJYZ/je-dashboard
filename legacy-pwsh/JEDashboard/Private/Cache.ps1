# Cache.ps1 - tiny TTL cache backed by a JSON file.
# Used to avoid re-running expensive system or git detections on every
# `inf` invocation. Process-scope in-memory cache is also used to avoid
# touching disk for the lifetime of a single PowerShell session.

Set-StrictMode -Version Latest

if (-not (Test-Path -Path 'function:script:JDWrite')) {
    function script:JDWrite {
        param([string]$Message, [string]$Level = 'Verbose')
        if ($Level -eq 'Error') {
            Microsoft.PowerShell.Utility\Write-Verbose -Message $Message
        } else {
            Microsoft.PowerShell.Utility\Write-Verbose -Message "[JEDashboard] $Message"
        }
    }
}

$script:JDCacheRoot = $null
$script:JDCacheMemory = @{}
$script:JDCacheInitialized = $false

function Initialize-JDCache {
    [CmdletBinding()]
    param()

    if ($script:JDCacheInitialized) { return }

    $base = if ($env:LOCALAPPDATA) {
        Join-Path -Path $env:LOCALAPPDATA -ChildPath 'JEDashboard'
    } elseif ($IsLinux -or $IsMacOS) {
        Join-Path -Path ($HOME) -ChildPath '.cache' | Join-Path -ChildPath 'JEDashboard'
    } else {
        Join-Path -Path $env:TEMP -ChildPath 'JEDashboard'
    }

    if (-not (Test-Path -LiteralPath $base)) {
        New-Item -ItemType Directory -Path $base -Force | Out-Null
    }

    $script:JDCacheRoot = $base
    $script:JDCacheInitialized = $true
}

function Get-JDCachePath {
    [CmdletBinding()]
    param()
    Initialize-JDCache
    return (Join-Path -Path $script:JDCacheRoot -ChildPath 'cache.json')
}

function Get-JDCachedValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][int]$TtlSeconds
    )

    $now = [DateTime]::UtcNow

    if ($script:JDCacheMemory.ContainsKey($Key)) {
        $entry = $script:JDCacheMemory[$Key]
        $entryExpires = [DateTime]::Parse($entry.ExpiresAt, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)
        if (($entryExpires -gt $now) -and $entry.Success) {
            return $entry.Value
        }
    }

    $path = Get-JDCachePath
    if (Test-Path -LiteralPath $path) {
        try {
            $raw = Get-Content -LiteralPath $path -Raw -ErrorAction Stop
            if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
            $all = $raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
            if ($all -and $all.ContainsKey($Key)) {
                $entry = $all[$Key]
                $expiresAt = [DateTime]::Parse($entry.ExpiresAt, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)
                if ($expiresAt -gt $now -and $entry.Success) {
                    $script:JDCacheMemory[$Key] = $entry
                    return $entry.Value
                }
            }
        } catch {
            JDWrite -Message "Cache read failure for $Key - $($_)" -Level Error
        }
    }
    return $null
}

function Set-JDCachedValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][int]$TtlSeconds,
        [Parameter(Mandatory)][object]$Value
    )

    Initialize-JDCache
    $entry = @{
        Success   = $true
        Value     = $Value
        ExpiresAt = ([DateTime]::UtcNow.AddSeconds($TtlSeconds)).ToString('o')
        UpdatedAt = ([DateTime]::UtcNow).ToString('o')
    }

    $script:JDCacheMemory[$Key] = $entry

    $path = Get-JDCachePath
    $all = @{}
    if (Test-Path -LiteralPath $path) {
        try {
            $raw = Get-Content -LiteralPath $path -Raw -ErrorAction Stop
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                $all = $raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
            }
        } catch {
            JDWrite -Message "Cache parse failure, resetting - $($_)" -Level Error
            $all = @{}
        }
    }
    $all[$Key] = $entry

    $tmp = "$path.tmp"
    $all | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $tmp -Encoding utf8NoBOM -Force
    Move-Item -LiteralPath $tmp -Destination $path -Force
}

function Clear-JDCache {
    [CmdletBinding()]
    param()
    $script:JDCacheMemory.Clear()
    $path = Get-JDCachePath
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-JDCached {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][int]$TtlSeconds,
        [Parameter(Mandatory)][scriptblock]$Producer
    )

    $cached = Get-JDCachedValue -Key $Key -TtlSeconds $TtlSeconds
    if ($null -ne $cached) { return $cached }

    $produced = & $Producer
    if ($null -ne $produced) {
        Set-JDCachedValue -Key $Key -TtlSeconds $TtlSeconds -Value $produced
    }
    return $produced
}
