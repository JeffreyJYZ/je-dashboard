# Vercel.ps1 - detect Vercel account, projects, and deployment status.
# Uses the Vercel CLI (`vercel whoami`, `vercel ls --format json`).

Set-StrictMode -Version Latest

function Get-JDCurrentVercelProject {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    $vdir = Join-Path $Path '.vercel'
    $pj = Join-Path $vdir 'project.json'
    if (Test-Path -LiteralPath $pj) {
        try {
            $obj = Get-Content -LiteralPath $pj -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            if ($obj.projectId) { return [string]$obj.projectId }
            if ($obj.name) { return [string]$obj.name }
        } catch {}
    }
    return $null
}

function Get-JDVercelAccount {
    [CmdletBinding()]
    [OutputType([string])]
    param()
    if (-not (Get-Command -Name 'vercel' -ErrorAction SilentlyContinue)) { return $null }
    $job = Start-Job -ScriptBlock { & vercel whoami 2>$null } -ErrorAction SilentlyContinue
    if ($job) {
        try { if ($job | Wait-Job -Timeout 3) {
            $out = Receive-Job -Job $job -Keep -ErrorAction SilentlyContinue
            if ($out) {
                $first = @($out | Where-Object { $_ -is [string] -and $_.Trim() -ne '' } | Select-Object -First 1)
                if ($first) { $u = $first.Trim(); Remove-Job -Job $job -Force; if ($u) { return $u } }
            }
        } else { Stop-Job -Job $job } } catch {}
        try { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue } catch {}
    }
    if ($env:VERCEL_ORG_ID -and $env:VERCEL_USER_NAME) { return $env:VERCEL_USER_NAME }
    if ($env:VERCEL_USER_NAME) { return $env:VERCEL_USER_NAME }
    return $null
}

function Get-JDVercelDeployments {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([int]$Limit = 50)
    if (-not (Get-Command -Name 'vercel' -ErrorAction SilentlyContinue)) {
        return [pscustomobject]@{ ContextName = $null; Deployments = @() }
    }
    $job = Start-Job -ScriptBlock {
        param($lim)
        $raw = & vercel ls --format json -y 2>$null
        if (-not $raw) { return @{ ContextName = $null; Deployments = @() } }
        $text = ($raw -join "`n")
        $obj = $text | ConvertFrom-Json -ErrorAction SilentlyContinue
        if (-not $obj) { return @{ ContextName = $null; Deployments = @() } }
        $deploys = @()
        foreach ($d in @($obj.deployments)) {
            $deploys += [pscustomobject]@{
                Name       = [string]$d.name
                Url        = [string]$d.url
                State      = [string]$d.state
                Target     = [string]$d.target
                CreatedAt  = [long]$d.createdAt
                ReadyAt    = if ($d.PSObject.Properties['ready'] -and $d.ready) { [long]$d.ready } else { 0 }
                CommitMsg  = if ($d.meta -and $d.meta.PSObject.Properties['githubCommitMessage']) { [string]$d.meta.githubCommitMessage } else { '' }
                CommitRef  = if ($d.meta -and $d.meta.PSObject.Properties['githubCommitRef'])     { [string]$d.meta.githubCommitRef }  else { '' }
            }
        }
        if ($deploys.Count -gt $lim) { $deploys = $deploys[0..($lim-1)] }
        return @{ ContextName = [string]$obj.contextName; Deployments = $deploys }
    } -ArgumentList $Limit -ErrorAction SilentlyContinue
    $result = [pscustomobject]@{ ContextName = $null; Deployments = @() }
    if ($job) {
        try { if ($job | Wait-Job -Timeout 8) {
            $out = Receive-Job -Job $job -Keep -ErrorAction SilentlyContinue
            if ($out) {
                $r = $null
                foreach ($o in @($out)) {
                    if ($null -eq $o) { continue }
                    $hasBoth = $false
                    if ($o -is [hashtable]) { $hasBoth = $o.ContainsKey('ContextName') -and $o.ContainsKey('Deployments') }
                    elseif ($o.PSObject) { $hasBoth = [bool]$o.PSObject.Properties['ContextName'] -and [bool]$o.PSObject.Properties['Deployments'] }
                    if ($hasBoth) { $r = $o; break }
                }
                if ($r) {
                    if ($r -is [hashtable]) {
                        $result.ContextName  = $r['ContextName']
                        $result.Deployments = @($r['Deployments'])
                    } else {
                        $result.ContextName  = $r.ContextName
                        $result.Deployments = @($r.Deployments)
                    }
                }
            }
        } else { Stop-Job -Job $job } } catch {}
        try { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue } catch {}
    }
    return $result
}

function Get-JDVercelInfo {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    return Invoke-JDCached -Key "vercel:$Path" -TtlSeconds 120 -Producer {
        $user = Get-JDVercelAccount
        $cur  = Get-JDCurrentVercelProject -Path $Path
        $all  = Get-JDVercelDeployments -Limit 50
        $byProject = [ordered]@{}
        foreach ($d in @($all.Deployments)) {
            $name = [string]$d.Name
            if (-not $name) { continue }
            if (-not $byProject.Contains($name)) { $byProject[$name] = @{ Prod = $null; Preview = $null; Latest = $null } }
            $slot = switch ([string]$d.Target) {
                'production' { 'Prod' }
                'preview'    { 'Preview' }
                default      { 'Latest' }
            }
            if ($null -eq $byProject[$name][$slot] -or [long]$d.CreatedAt -gt [long]$byProject[$name][$slot].CreatedAt) {
                $byProject[$name][$slot] = $d
            }
            if ($null -eq $byProject[$name]['Latest'] -or [long]$d.CreatedAt -gt [long]$byProject[$name]['Latest'].CreatedAt) {
                $byProject[$name]['Latest'] = $d
            }
        }
        $info = [ordered]@{
            Account         = $user
            ContextName     = $all.ContextName
            CurrentProject  = $cur
            Projects        = $byProject
            TotalDeploys    = @($all.Deployments).Count
        }
        return $info
    }
}
