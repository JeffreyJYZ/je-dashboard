# Common.ps1 - shared helpers used by every detector.

Set-StrictMode -Version Latest

$script:JDCommandCache = @{}
$script:JDToolVersionCache = @{}

function Test-JDCommand {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$Command)
    if ($script:JDCommandCache.ContainsKey($Command)) {
        return [bool]$script:JDCommandCache[$Command]
    }
    $exists = [bool](Get-Command -Name $Command -ErrorAction SilentlyContinue)
    $script:JDCommandCache[$Command] = $exists
    return $exists
}

function Get-JDToolVersion {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][string]$Command,
        [string[]]$VersionArgs = @('--version'),
        [string]$Pattern = '(\d+\.\d+(?:\.\d+)?)',
        [int]$TimeoutMs = 3000
    )

    if (-not (Test-JDCommand -Command $Command)) { return $null }

    $cacheKey = "${Command}|$(($VersionArgs -join ' '))|$Pattern"
    if ($script:JDToolVersionCache.ContainsKey($cacheKey)) {
        return $script:JDToolVersionCache[$cacheKey]
    }

    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = $Command
    foreach ($a in $VersionArgs) { [void]$psi.ArgumentList.Add($a) }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow  = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding  = [System.Text.Encoding]::UTF8

    $p = [System.Diagnostics.Process]::new()
    $p.StartInfo = $psi
    $result = $null
    try {
        if (-not $p.Start()) { return $null }
        $exited = $p.WaitForExit($TimeoutMs)
        if (-not $exited) {
            try { $p.Kill($true) } catch {}
            return $null
        }
        $out = $p.StandardOutput.ReadToEnd().Trim()
        $err = $p.StandardError.ReadToEnd().Trim()
        $combined = if ($out) { $out } else { $err }
        if ([string]::IsNullOrWhiteSpace($combined)) { return $null }
        $first = ($combined -split "(`r`n|`n)") | Select-Object -First 1
        $m = [System.Text.RegularExpressions.Regex]::Match([string]$first, $Pattern)
        if ($m.Success) {
            $result = $m.Groups[1].Value
        } else {
            $result = [string]$first
        }
    } finally {
        try { $p.Dispose() } catch {}
    }

    $script:JDToolVersionCache[$cacheKey] = $result
    return $result
}

function Get-JDProcessCount {
    [CmdletBinding()]
    [OutputType([int])]
    param([string]$Name)
    try {
        return ([System.Diagnostics.Process]::GetProcessesByName($Name) | Measure-Object).Count
    } catch {
        return 0
    }
}

function Get-JDFileVersion {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path -ErrorAction SilentlyContinue)) { return $null }
    try {
        $vi = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($Path)
        if ($vi.FileVersion) { return $vi.FileVersion }
        if ($vi.ProductVersion) { return $vi.ProductVersion }
    } catch {}
    return $null
}

function ConvertTo-JDSize {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][double]$Bytes)
    if ($Bytes -ge 1GB) { return ('{0:N1}G' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ('{0:N1}M' -f ($Bytes / 1MB)) }
    if ($Bytes -ge 1KB) { return ('{0:N1}K' -f ($Bytes / 1KB)) }
    return ('{0}B' -f [int]$Bytes)
}

function ConvertTo-JDDoubleSafe {
    [CmdletBinding()]
    [OutputType([double])]
    param([object]$Value)
    if ($null -eq $Value) { return 0.0 }
    if ($Value -is [double]) { return $Value }
    if ($Value -is [int] -or $Value -is [long] -or $Value -is [single] -or $Value -is [decimal]) { return [double]$Value }
    $s = [string]$Value
    if ([string]::IsNullOrWhiteSpace($s)) { return 0.0 }
    $clean = $s -replace '[\u00A0\u202F\s,]+', ''
    $clean = $clean -replace '[^0-9eE\.\-\+]', ''
    if ([string]::IsNullOrWhiteSpace($clean)) { return 0.0 }
    [double]$r = 0.0
    if (-not [double]::TryParse($clean, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$r)) { return 0.0 }
    return $r
}

function Format-JDPercent {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][double]$Value,
        [int]$Decimals = 0
    )
    if ($Value -lt 0) { $Value = 0 }
    if ($Value -gt 100) { $Value = 100 }
    $fmt = ('{0:N' + $Decimals + '}')
    return ('{0}%' -f ($fmt -f $Value))
}

function Get-JDRepoRoot {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Path = (Get-Location).Path)

    if ([string]::IsNullOrEmpty($Path)) { return $null }
    $git = Get-Command -Name 'git' -ErrorAction SilentlyContinue
    if (-not $git) { return $null }
    try {
        $root = & git -C $Path rev-parse --show-toplevel 2>$null
        if ($LASTEXITCODE -eq 0 -and $root) {
            return $root.Trim()
        }
    } catch {}
    return $null
}

function Read-JDPackageJson {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try {
        $raw = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop
        if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
        return ($raw | ConvertFrom-Json -AsHashtable)
    } catch {
        return $null
    }
}
