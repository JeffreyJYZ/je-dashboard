# Languages.ps1 - detect installed language toolchains. Results are cached
# per-host because toolchain versions change rarely.

Set-StrictMode -Version Latest

function Get-JDLanguageInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    return Invoke-JDCached -Key 'languages' -TtlSeconds 600 -Producer {
        $jobs = [System.Collections.Generic.List[object]]::new()
        $specs = @(
            @{ Key='node';        Cmd='node';        Args=@('--version'); Pat='v?(\d+\.\d+\.\d+)' },
            @{ Key='npm';         Cmd='npm';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='pnpm';        Cmd='pnpm';        Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='yarn';        Cmd='yarn';        Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='bun';         Cmd='bun';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='deno';        Cmd='deno';        Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='typescript';  Cmd='tsc';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='npx';         Cmd='npx';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='rustc';       Cmd='rustc';       Args=@('--version'); Pat='rustc (\d+\.\d+\.\d+)' },
            @{ Key='cargo';       Cmd='cargo';       Args=@('--version'); Pat='cargo (\d+\.\d+\.\d+)' },
            @{ Key='rustup';      Cmd='rustup';      Args=@('--version'); Pat='rustup (\d+\.\d+\.\d+)' },
            @{ Key='gcc';         Cmd='gcc';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='g++';         Cmd='g++';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='clang';       Cmd='clang';       Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='clang++';     Cmd='clang++';     Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='cmake';       Cmd='cmake';       Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='ninja';       Cmd='ninja';       Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='mingw';       Cmd='mingw32-make'; Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='make';        Cmd='make';        Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='go';          Cmd='go';          Args=@('version');   Pat='go(\d+\.\d+(?:\.\d+)?)' },
            @{ Key='uv';          Cmd='uv';          Args=@('--version'); Pat='uv (\d+\.\d+\.\d+)' },
            @{ Key='pip';         Cmd='pip';         Args=@('--version'); Pat='pip (\d+\.\d+\.\d+)' },
            @{ Key='poetry';      Cmd='poetry';      Args=@('--version'); Pat='Poetry \(version (\d+\.\d+\.\d+)\)' },
            @{ Key='java';        Cmd='java';        Args=@('--version'); Pat='"(\d+(?:\.\d+)?(?:\.\d+)?)"' },
            @{ Key='javac';       Cmd='javac';       Args=@('--version'); Pat='javac (\d+(?:\.\d+)?(?:\.\d+)?)' },
            @{ Key='gradle';      Cmd='gradle';      Args=@('--version'); Pat='Gradle (\d+(?:\.\d+)?(?:\.\d+)?)' },
            @{ Key='maven';       Cmd='mvn';         Args=@('--version'); Pat='Apache Maven (\d+(?:\.\d+)?(?:\.\d+)?)' },
            @{ Key='dotnet';      Cmd='dotnet';      Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='zig';         Cmd='zig';         Args=@('version');   Pat='(\d+\.\d+\.\d+)' },
            @{ Key='php';         Cmd='php';         Args=@('--version'); Pat='PHP (\d+\.\d+\.\d+)' },
            @{ Key='composer';    Cmd='composer';    Args=@('--version'); Pat='Composer version (\d+\.\d+\.\d+)' },
            @{ Key='ruby';        Cmd='ruby';        Args=@('--version'); Pat='ruby (\d+\.\d+\.\d+)' },
            @{ Key='gem';         Cmd='gem';         Args=@('--version'); Pat='(\d+\.\d+\.\d+)' },
            @{ Key='bundler';     Cmd='bundle';      Args=@('--version'); Pat='Bundler version (\d+\.\d+\.\d+)' }
        )

        foreach ($s in $specs) {
            if (-not (Test-JDCommand -Command $s.Cmd)) { continue }
            $j = Start-Job -ScriptBlock {
                param($cmd, [string[]]$vargs, $pat)
                $psi = [System.Diagnostics.ProcessStartInfo]::new()
                $psi.FileName = $cmd
                foreach ($a in $vargs) { $psi.ArgumentList.Add($a) }
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError  = $true
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow  = $true
                $p = [System.Diagnostics.Process]::new()
                $p.StartInfo = $psi
                try {
                    if (-not $p.Start()) { return $null }
                    $exited = $p.WaitForExit(1000)
                    if (-not $exited) {
                        try { $p.Kill($true) } catch {}
                        return $null
                    }
                    $out = $p.StandardOutput.ReadToEnd().Trim()
                    $err = $p.StandardError.ReadToEnd().Trim()
                    $combined = if ($out) { $out } else { $err }
                    if ([string]::IsNullOrWhiteSpace($combined)) { return $null }
                    $first = ($combined -split "(`r`n|`n)") | Select-Object -First 1
                    $m = [System.Text.RegularExpressions.Regex]::Match([string]$first, $pat)
                    if ($m.Success) { return $m.Groups[1].Value }
                    return ([string]$first).Trim()
                } finally {
                    try { $p.Dispose() } catch {}
                }
            } -ArgumentList $s.Cmd, $s.Args, $s.Pat
            $jobs.Add([pscustomobject]@{ Key = $s.Key; Job = $j })
        }

        $info = [ordered]@{}
        foreach ($j in $jobs) {
            $version = $null
            if (Wait-Job -Job $j.Job -Timeout 2) {
                $r = Receive-Job -Job $j.Job -ErrorAction SilentlyContinue
                if ($r -is [array]) { $r = $r[0] }
                if ($r) { $version = [string]$r }
            }
            Remove-Job -Job $j.Job -Force -ErrorAction SilentlyContinue
            $info[$j.Key] = $version
        }

        # Specialised probes that don't fit the generic Cmd/Args/Pat tuple
        $info['msvc']      = Get-JDMSVCVersion
        $info['python']    = Get-JDPythonVersion -Command 'python'  -VersionArgs @('--version')
        $info['python3']   = Get-JDPythonVersion -Command 'python3' -VersionArgs @('--version')
        $info['dotnetSdk'] = Get-JDDotNetSdkList

        return $info
    }
}

function Get-JDMSVCVersion {
    [CmdletBinding()]
    param()
    $paths = @(
        (Join-Path $env:ProgramFiles 'Microsoft Visual Studio'),
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio')
    )
    foreach ($base in $paths) {
        if (-not (Test-Path -LiteralPath $base)) { continue }
        try {
            $vswhere = Join-Path $base 'Installer\\vswhere.exe'
            if (Test-Path -LiteralPath $vswhere) {
                $out = & $vswhere -latest -property installationVersion 2>$null
                if ($out) { return $out.Trim() }
            }
        } catch {}
        try {
            $years = Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^\d{4}$' } |
                Sort-Object -Property Name -Descending |
                Select-Object -First 1
            if ($years) { return $years.Name }
        } catch {}
    }
    return $null
}

function Get-JDPythonVersion {
    [CmdletBinding()]
    param([string]$Command, [string[]]$VersionArgs)
    if (-not (Get-Command -Name $Command -ErrorAction SilentlyContinue)) { return $null }
    try {
        $out = & $Command @VersionArgs 2>$null
        if ($out) {
            $m = [System.Text.RegularExpressions.Regex]::Match($out, 'Python (\d+\.\d+\.\d+)')
            if ($m.Success) { return $m.Groups[1].Value }
        }
    } catch {}
    return $null
}

function Get-JDDotNetSdkList {
    [CmdletBinding()]
    param()
    if (-not (Get-Command -Name 'dotnet' -ErrorAction SilentlyContinue)) { return @() }
    try {
        $list = & dotnet --list-sdks 2>$null
        $runtimes = & dotnet --list-runtimes 2>$null
        $out = @{
            Sdks     = @($list)
            Runtimes = @($runtimes)
        }
        return $out
    } catch {
        return @()
    }
}
