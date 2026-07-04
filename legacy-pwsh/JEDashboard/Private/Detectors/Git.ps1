# Git.ps1 - detect git state in the current working directory (or a project
# override). The detector is cheap to re-run so it uses a short TTL.

Set-StrictMode -Version Latest

function Get-JDGitInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path)

    if ([string]::IsNullOrEmpty($Path)) {
        $Path = (Get-Location).Path
    }
    $repo = Get-JDRepoRoot -Path $Path
    if (-not $repo) {
        return [ordered]@{ IsRepo = $false; Path = $Path }
    }

    return Invoke-JDCached -Key "git:$repo" -TtlSeconds 15 -Producer {
        $info = [ordered]@{
            IsRepo        = $true
            Path          = $repo
            Branch        = $null
            Detached      = $false
            Ahead         = 0
            Behind        = 0
            Staged        = 0
            Modified      = 0
            Untracked     = 0
            Conflicted    = 0
            StashCount    = 0
            LatestHash    = $null
            LatestShort   = $null
            LatestSubject = $null
            LatestAge     = $null
            LatestAuthor  = $null
            RemoteUrl     = $null
            SizeBytes     = 0
            SizePretty    = $null
            Upstream      = $null
        }

        $info.Branch = (& git -C $repo symbolic-ref --short -q HEAD 2>$null)
        if (-not $info.Branch) {
            $info.Branch = (& git -C $repo rev-parse --short HEAD 2>$null)
            $info.Detached = $true
        }
        $info.LatestShort   = (& git -C $repo rev-parse --short HEAD 2>$null)
        $info.LatestHash    = (& git -C $repo rev-parse HEAD 2>$null)
        $info.LatestSubject = (& git -C $repo log -1 --pretty=%s 2>$null)
        $info.LatestAuthor  = (& git -C $repo log -1 --pretty=%an 2>$null)
        $info.LatestAge     = (& git -C $repo log -1 --pretty=%cr 2>$null)

        $remoteUrl = (& git -C $repo config --get remote.origin.url 2>$null)
        $info.RemoteUrl = $remoteUrl

        $upstream = (& git -C $repo rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null)
        if ($upstream) {
            $info.Upstream = $upstream
            $counts = (& git -C $repo rev-list --left-right --count "$upstream...HEAD" 2>$null)
            if ($counts) {
                $parts = $counts -split "`t"
                if ($parts.Count -ge 2) {
                    $info.Behind = [int]$parts[0]
                    $info.Ahead  = [int]$parts[1]
                }
            }
        }

        $porcelain = (& git -C $repo status --porcelain --branch 2>$null)
        if ($porcelain) {
            foreach ($line in $porcelain) {
                if ($line.Length -lt 3) { continue }
                $x = $line[0]
                $y = $line[1]
                $sub = $line.Substring(3)
                if ($x -eq '?' -and $y -eq '?') {
                    $info.Untracked++
                } elseif ($x -in 'U','A','D','R','C' -or $y -in 'U','D') {
                    $info.Conflicted++
                } else {
                    switch ($x) {
                        'M' { $info.Staged++ }
                        'A' { $info.Staged++ }
                        'D' { $info.Staged++ }
                        'R' { $info.Staged++ }
                        'C' { $info.Staged++ }
                    }
                    switch ($y) {
                        'M' { $info.Modified++ }
                        'D' { $info.Modified++ }
                    }
                }
            }
        }

        try {
            $stashes = (& git -C $repo stash list 2>$null)
            if ($stashes) { $info.StashCount = ($stashes | Measure-Object).Count }
        } catch {}

        try {
            $du = (& git -C $repo count-objects -v 2>$null) | Where-Object { $_ -match '^size-pack:\s+(\d+)' } | ForEach-Object { [int]($_.Substring(11).Trim()) }
            if ($du) {
                $info.SizeBytes = $du
                $info.SizePretty = ConvertTo-JDSize -Bytes $du
            }
        } catch {}

        return $info
    }
}
