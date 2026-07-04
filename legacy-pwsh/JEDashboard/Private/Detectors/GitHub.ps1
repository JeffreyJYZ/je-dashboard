# GitHub.ps1 - detect GitHub presence: user, repo count, current repo.

Set-StrictMode -Version Latest

function Get-JDGitHubUser {
    [CmdletBinding()]
    [OutputType([string])]
    param()
    if (Get-Command -Name 'gh' -ErrorAction SilentlyContinue) {
        $job = Start-Job -ScriptBlock { & gh api user --jq .login 2>$null } -ErrorAction SilentlyContinue
        if ($job) {
            try { if ($job | Wait-Job -Timeout 2) {
                $out = Receive-Job -Job $job -Keep
                if ($out) { $u = ($out | Select-Object -First 1).Trim(); Remove-Job -Job $job -Force; if ($u) { return $u } }
            } else { Stop-Job -Job $job } } catch {}
            try { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue } catch {}
        }
    }
    if ($env:GITHUB_USER) { return $env:GITHUB_USER }
    try {
        $cfg = & git config --global github.user 2>$null
        if ($cfg) { return $cfg.Trim() }
    } catch {}
    return $null
}

function Get-JDGitHubRepoCount {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$User)
    $result = @{ Public = 0; Private = 0 }
    if (-not $User) { return $result }
    if (-not (Get-Command -Name 'gh' -ErrorAction SilentlyContinue)) {
        return $result
    }
    $job = Start-Job -ScriptBlock {
        param($u)
        $authed = & gh api user --jq .login 2>$null
        $authedUser = if ($authed) { ($authed | Select-Object -First 1).Trim() } else { '' }
        $isOwner = ($authedUser -and ($authedUser -ieq $u))
        $public = 0; $private = 0
        if ($isOwner) {
            $page = 1
            while ($true) {
                $batch = & gh api "user/repos?per_page=100&page=$page" 2>$null
                if (-not $batch) { break }
                $items = $batch | ConvertFrom-Json -ErrorAction SilentlyContinue
                if (-not $items -or $items.Count -eq 0) { break }
                foreach ($r in $items) {
                    if ($r.PSObject.Properties['private'] -and $r.private) { $private++ } else { $public++ }
                }
                if ($items.Count -lt 100) { break }
                $page++
                if ($page -gt 20) { break }
            }
        } else {
            $pub = & gh api "users/$u" --jq .public_repos 2>$null | Select-Object -First 1
            if ($pub -match '^\d+$') { $public = [int]$pub }
        }
        return [pscustomobject]@{ Public = $public; Private = $private }
    } -ArgumentList $User -ErrorAction SilentlyContinue
    if ($job) {
        try { if ($job | Wait-Job -Timeout 5) {
            $out = Receive-Job -Job $job -Keep -ErrorAction SilentlyContinue
            if ($out) {
                $r = $null
                foreach ($o in @($out)) {
                    if ($null -eq $o) { continue }
                    $hasBoth = $false
                    if ($o -is [pscustomobject] -or $o.PSObject) {
                        $hasBoth = [bool]$o.PSObject.Properties['Public'] -and [bool]$o.PSObject.Properties['Private']
                    }
                    if ($hasBoth) { $r = $o; break }
                }
                if ($r) {
                    $result.Public  = [int]$r.Public
                    $result.Private = [int]$r.Private
                }
            }
        } else { Stop-Job -Job $job } } catch {}
        try { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue } catch {}
    }
    return $result
}

function Get-JDCurrentRepo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    $info = [ordered]@{
        IsGitHub = $false
        Owner    = $null
        Name     = $null
        Url      = $null
    }
    try {
        $remote = & git -C $Path remote get-url origin 2>$null
        if ($remote) {
            $info.Url = $remote.Trim()
            if ($remote -match 'github\.com[:/](?<o>[^/]+)/(?<n>[^/\s]+?)(?:\.git)?$') {
                $info.IsGitHub = $true
                $info.Owner = $Matches['o']
                $info.Name  = $Matches['n']
            }
        }
    } catch {}
    return $info
}

function Get-JDGitHubTopRepos {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([string]$User, [int]$Limit = 5)
    $result = [pscustomobject]@{
        TopStarred = @()
        TopPushed  = @()
    }
    if (-not $User) { return $result }
    if (-not (Get-Command -Name 'gh' -ErrorAction SilentlyContinue)) { return $result }
    $job = Start-Job -ScriptBlock {
        param($u, $lim)
        $authed = & gh api user --jq .login 2>$null
        $authedUser = if ($authed) { ($authed | Select-Object -First 1).Trim() } else { '' }
        $isOwner = ($authedUser -and ($authedUser -ieq $u))
        if (-not $isOwner) { return @{ TopStarred = @(); TopPushed = @() } }
        $all = @()
        $page = 1
        while ($true) {
            $batch = & gh api "user/repos?per_page=100&page=$page" 2>$null
            if (-not $batch) { break }
            $items = $batch | ConvertFrom-Json -ErrorAction SilentlyContinue
            if (-not $items -or $items.Count -eq 0) { break }
            foreach ($r in $items) {
                $pushedDt = $null
                if ($r.pushed_at) { try { $pushedDt = [datetime]$r.pushed_at } catch {} }
                $all += [pscustomobject]@{
                    Name        = [string]$r.name
                    FullName    = [string]$r.full_name
                    Stars       = [int]$r.stargazers_count
                    PushedAt    = $pushedDt
                    Language    = [string]$r.language
                    Private     = [bool]$r.private
                }
            }
            if ($items.Count -lt 100) { break }
            $page++
            if ($page -gt 20) { break }
        }
        $topStarred = @($all | Sort-Object -Property @{ Expression='Stars'; Descending=$true }, @{ Expression='Name'; Descending=$false } | Select-Object -First $lim)
        $topPushed  = @($all | Where-Object { $_.PushedAt } | Sort-Object -Property @{ Expression='PushedAt'; Descending=$true } | Select-Object -First $lim)
        return @{ TopStarred = $topStarred; TopPushed = $topPushed }
    } -ArgumentList @($User, $Limit) -ErrorAction SilentlyContinue
    if ($job) {
        try { if ($job | Wait-Job -Timeout 5) {
            $out = Receive-Job -Job $job -Keep -ErrorAction SilentlyContinue
            if ($out) {
                $r = $null
                foreach ($o in @($out)) {
                    if ($null -eq $o) { continue }
                    $hasStars = $false
                    if ($o -is [hashtable]) { $hasStars = $o.ContainsKey('TopStarred') }
                    elseif ($o.PSObject) { $hasStars = [bool]$o.PSObject.Properties['TopStarred'] }
                    if ($hasStars) { $r = $o; break }
                }
                if ($r) {
                    if ($r -is [hashtable]) {
                        $result.TopStarred = @($r['TopStarred'])
                        $result.TopPushed  = @($r['TopPushed'])
                    } else {
                        $result.TopStarred = @($r.TopStarred)
                        $result.TopPushed  = @($r.TopPushed)
                    }
                }
            }
        } else { Stop-Job -Job $job } } catch {}
        try { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue } catch {}
    }
    return $result
}

function Get-JDGitHubInfo {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    return Invoke-JDCached -Key "github:$Path" -TtlSeconds 300 -Producer {
        $user = Get-JDGitHubUser
        $repo = Get-JDCurrentRepo -Path $Path
        $counts = if ($user) { Get-JDGitHubRepoCount -User $user } else { @{ Public = 0; Private = 0 } }
        $top    = if ($user) { Get-JDGitHubTopRepos -User $user -Limit 5 } else { [pscustomobject]@{ TopStarred = @(); TopPushed = @() } }
        $info = [ordered]@{
            User          = $user
            PublicRepos   = [int]$counts.Public
            PrivateRepos  = [int]$counts.Private
            RepoCount     = [int]$counts.Public
            CurrentRepo   = $repo
            TopStarred    = @($top.TopStarred)
            TopPushed     = @($top.TopPushed)
        }
        return $info
    }
}
