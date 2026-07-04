# Databases.ps1 - detect installed database CLIs and frameworks referenced
# from the project.

Set-StrictMode -Version Latest

function Get-JDDatabaseInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path)

    if ([string]::IsNullOrEmpty($Path)) {
        $Path = (Get-Location).Path
    }
    return Invoke-JDCached -Key "db:$Path" -TtlSeconds 60 -Producer {
        $info = [ordered]@{
            Found = @()
            Versions = @{}
        }
        $map = @{
            'psql'      = 'postgres'
            'postgres'  = 'postgres'
            'mysql'     = 'mysql'
            'mariadb'   = 'mysql'
            'sqlite3'   = 'sqlite'
            'mongod'    = 'mongodb'
            'mongosh'   = 'mongodb'
            'redis-cli' = 'redis'
        }
        foreach ($cmd in $map.Keys) {
            $v = Get-JDToolVersion -Command $cmd -VersionArgs @('--version') -Pattern '(\d+\.\d+(?:\.\d+)?)'
            if ($v) {
                $name = $map[$cmd]
                $info.Found += $name
                $info.Versions[$name] = $v
            }
        }
        $info.Found = @($info.Found | Sort-Object -Unique)
        $pkg = Join-Path -Path $Path -ChildPath 'package.json'
        if (Test-Path -LiteralPath $pkg) {
            $p = Read-JDPackageJson -Path $pkg
            $deps = @{}
            if ($p.dependencies) { foreach ($k in $p.dependencies.Keys) { $deps[$k] = $p.dependencies[$k] } }
            if ($p.devDependencies) { foreach ($k in $p.devDependencies.Keys) { $deps[$k] = $p.devDependencies[$k] } }
            if ($deps.ContainsKey('prisma') -or $deps.ContainsKey('@prisma/client')) { $info.Found += 'prisma' }
            if ($deps.ContainsKey('drizzle-orm')) { $info.Found += 'drizzle' }
            if ($deps.ContainsKey('mongoose')) { $info.Found += 'mongodb' }
            $info.Found = @($info.Found | Sort-Object -Unique)
        }
        return $info
    }
}

function Get-JDCloudInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    return Invoke-JDCached -Key 'cloud' -TtlSeconds 600 -Producer {
        $info = [ordered]@{
            Found = @()
            Versions = @{}
        }
        $map = [ordered]@{
            'vercel'    = 'vercel'
            'netlify'   = 'netlify'
            'wrangler'  = 'cloudflare'
            'aws'       = 'aws'
            'az'        = 'azure'
            'gcloud'    = 'gcloud'
            'docker'    = 'docker'
            'podman'    = 'podman'
            'kubectl'   = 'kubectl'
            'helm'      = 'helm'
            'terraform' = 'terraform'
            'pulumi'    = 'pulumi'
        }
        $specs = @{
            'kubectl'   = @{ Args = @('version','--client=true');                Pat = 'v(\d+\.\d+\.\d+)' }
            'helm'      = @{ Args = @('version','--short');                       Pat = 'v(\d+\.\d+\.\d+)' }
            'terraform' = @{ Args = @('version','-json');                        Pat = '"version":"v?(\d+\.\d+\.\d+)"' }
            'gcloud'    = @{ Args = @('version','--format=value\(version\)');   Pat = '(\d+\.\d+\.\d+)' }
            'aws'       = @{ Args = @('--version');                              Pat = 'aws-cli/(\d+\.\d+\.\d+)' }
            'azure'     = @{ Args = @('version','--output','tsv');              Pat = '(\d+\.\d+\.\d+)' }
            'az'        = @{ Args = @('version','--output','tsv');              Pat = '(\d+\.\d+\.\d+)' }
            'vercel'    = @{ Args = @('--version');                              Pat = '(\d+\.\d+\.\d+)' }
            'netlify'   = @{ Args = @('--version');                              Pat = '(\d+\.\d+\.\d+)' }
            'wrangler'  = @{ Args = @('--version');                              Pat = '(\d+\.\d+\.\d+)' }
            'docker'    = @{ Args = @('--version');                              Pat = '(\d+\.\d+\.\d+)' }
            'podman'    = @{ Args = @('--version');                              Pat = '(\d+\.\d+\.\d+)' }
            'pulumi'    = @{ Args = @('version');                                Pat = 'v?(\d+\.\d+\.\d+)' }
        }
        $jobs = [System.Collections.Generic.List[object]]::new()
        foreach ($cmd in $map.Keys) {
            if (-not (Test-JDCommand -Command $cmd)) { continue }
            $spec = $specs[$cmd]
            $j = Start-Job -ScriptBlock {
                param($c, $s)
                $psi = [System.Diagnostics.ProcessStartInfo]::new()
                $psi.FileName = $c
                foreach ($a in $s.Args) { [void]$psi.ArgumentList.Add($a) }
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError  = $true
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow  = $true
                $p = [System.Diagnostics.Process]::new()
                $p.StartInfo = $psi
                try {
                    if (-not $p.Start()) { return $null }
                    $exited = $p.WaitForExit(1000)
                    if (-not $exited) { try { $p.Kill($true) } catch {}; return $null }
                    $out = $p.StandardOutput.ReadToEnd().Trim()
                    $err = $p.StandardError.ReadToEnd().Trim()
                    $combined = if ($out) { $out } else { $err }
                    if ([string]::IsNullOrWhiteSpace($combined)) { return $null }
                    $first = ($combined -split "(`r`n|`n)") | Select-Object -First 1
                    $m = [System.Text.RegularExpressions.Regex]::Match([string]$first, $s.Pat)
                    if ($m.Success) { return $m.Groups[1].Value }
                    return ([string]$first).Trim()
                } finally { try { $p.Dispose() } catch {} }
            } -ArgumentList @($cmd, $spec)
            $jobs.Add([pscustomobject]@{ Cmd = $cmd; Job = $j })
        }
        foreach ($j in $jobs) {
            $version = $null
            if (Wait-Job -Job $j.Job -Timeout 2) {
                $r = Receive-Job -Job $j.Job -ErrorAction SilentlyContinue
                if ($r -is [array]) { $r = $r[0] }
                if ($r) { $version = [string]$r }
            }
            Remove-Job -Job $j.Job -Force -ErrorAction SilentlyContinue
            if ($version) {
                $name = $map[$j.Cmd]
                $info.Found += $name
                $info.Versions[$name] = $version
            }
        }
        $info.Found = @($info.Found | Sort-Object -Unique)
        return $info
    }
}

function Get-JDEditorInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    return Invoke-JDCached -Key 'editors' -TtlSeconds 600 -Producer {
        $info = [ordered]@{
            Found = @()
            Versions = @{}
        }

        $localBase = $env:LOCALAPPDATA
        $exeChecks = [ordered]@{
            'vscode'           = @(
                (Join-Path $localBase 'Programs\\Microsoft VS Code\\Code.exe'),
                (Join-Path ${env:ProgramFiles(x86)} 'Microsoft VS Code\\Code.exe')
            )
            'vscode_insiders'  = @(
                (Join-Path $localBase 'Programs\\Microsoft VS Code Insiders\\Code - Insiders.exe')
            )
            'cursor'           = @(
                (Join-Path $localBase 'Programs\\cursor\\Cursor.exe'),
                (Join-Path $localBase 'Programs\\Cursor\\Cursor.exe')
            )
            'windsurf'         = @(
                (Join-Path $localBase 'Programs\\Windsurf\\Windsurf.exe')
            )
            'zed'              = @(
                (Join-Path $localBase 'Programs\\Zed\\Zed.exe')
            )
            'jetbrains_intellij' = @(
                (Join-Path $localBase 'JetBrains\\Toolbox\\apps\\IDEA-U\\ch-0\\*\\jbr\\bin\\java.exe')
            )
        }
        foreach ($name in $exeChecks.Keys) {
            foreach ($p in $exeChecks[$name]) {
                if ($p -and (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) {
                    $v = Get-JDFileVersion -Path $p
                    $info.Found += $name
                    if ($v) { $info.Versions[$name] = $v }
                    break
                }
            }
        }

        # Only call --version on CLI editors. GUI editors (cursor, code, etc.)
        # often launch the app when given --version which would hang the
        # detection.
        $cliEditors = [ordered]@{
            'nvim'    = @{ Args = @('--version');            Pattern = 'NVIM v(\d+\.\d+\.\d+)' }
            'vim'     = @{ Args = @('--version');            Pattern = 'VIM - Vi IMproved (\d+\.\d+)' }
        }
        foreach ($cmd in $cliEditors.Keys) {
            $v = Get-JDToolVersion -Command $cmd -VersionArgs $cliEditors[$cmd].Args -Pattern $cliEditors[$cmd].Pattern
            if ($v) {
                $name = if ($cmd -eq 'nvim') { 'neovim' } else { 'vim' }
                $info.Found += $name
                $info.Versions[$name] = $v
            }
        }

        $info.Found = @($info.Found | Sort-Object -Unique)
        return $info
    }
}
