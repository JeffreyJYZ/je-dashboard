# Themes.ps1 - built-in colour palettes for the dashboard.
# Each theme defines the named slots the renderer consults. The default is
# Ocean. Themes are returned as hashtables (cheap to clone, easy to extend
# in user config) rather than PSCustomObjects.

Set-StrictMode -Version Latest

function Get-JEDTheme {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter()]
        [ValidateSet('Ocean', 'Arctic', 'Vercel', 'Catppuccin', 'TokyoNight', 'Nord', 'Dracula')]
        [string] $Name = 'Ocean'
    )

    switch ($Name) {
        'Ocean' {
            @{
                Name           = 'Ocean'
                Background     = ''
                Foreground     = "#CFE9F2"
                Primary        = "#5EE3D3"
                Secondary      = "#22B8CF"
                Accent         = "#7DF9FF"
                Muted          = "#5C7A88"
                Border         = "#1F6F7F"
                BorderAccent   = "#5EE3D3"
                Title          = "#7DF9FF"
                User           = "#7DF9FF"
                Host           = "#22B8CF"
                Key            = "#5EE3D3"
                Value          = "#CFE9F2"
                Subtle         = "#5C7A88"
                Good           = "#7DDFA1"
                Warn           = "#F2C879"
                Bad            = "#F28B82"
                GitBranch      = "#7DF9FF"
                GitAhead       = "#7DDFA1"
                GitBehind      = "#F2C879"
                GitModified    = "#F2C879"
                GitStaged      = "#7DDFA1"
                GitUntracked   = "#5C7A88"
                GitConflict    = "#F28B82"
                CPU            = "#5EE3D3"
                RAM            = "#7DF9FF"
                Disk           = "#22B8CF"
                GPU            = "#5EE3D3"
                Battery        = "#7DDFA1"
                Network        = "#7DDFA1"
                Language       = "#7DF9FF"
                Framework      = "#5EE3D3"
                Database       = "#22B8CF"
                Cloud          = "#5EE3D3"
                Editor         = "#7DF9FF"
                Project        = "#7DF9FF"
            }
        }
        'Arctic' {
            @{
                Name           = 'Arctic'
                Background     = ''
                Foreground     = "#E6F1FF"
                Primary        = "#A5F2FC"
                Secondary      = "#7AC4E0"
                Accent         = "#C7F2FF"
                Muted          = "#5A7A92"
                Border         = "#2D5A7B"
                BorderAccent   = "#A5F2FC"
                Title          = "#C7F2FF"
                User           = "#C7F2FF"
                Host           = "#7AC4E0"
                Key            = "#A5F2FC"
                Value          = "#E6F1FF"
                Subtle         = "#5A7A92"
                Good           = "#9EE5C2"
                Warn           = "#F2D08A"
                Bad            = "#F08585"
                GitBranch      = "#C7F2FF"
                GitAhead       = "#9EE5C2"
                GitBehind      = "#F2D08A"
                GitModified    = "#F2D08A"
                GitStaged      = "#9EE5C2"
                GitUntracked   = "#5A7A92"
                GitConflict    = "#F08585"
                CPU            = "#A5F2FC"
                RAM            = "#C7F2FF"
                Disk           = "#7AC4E0"
                GPU            = "#A5F2FC"
                Battery        = "#9EE5C2"
                Network        = "#9EE5C2"
                Language       = "#C7F2FF"
                Framework      = "#A5F2FC"
                Database       = "#7AC4E0"
                Cloud          = "#A5F2FC"
                Editor         = "#C7F2FF"
                Project        = "#C7F2FF"
            }
        }
        'Vercel' {
            @{
                Name           = 'Vercel'
                Background     = ''
                Foreground     = "#EDEDED"
                Primary        = "#FFFFFF"
                Secondary      = "#A0A0A0"
                Accent         = "#0070F3"
                Muted          = "#666666"
                Border         = "#333333"
                BorderAccent   = "#FFFFFF"
                Title          = "#FFFFFF"
                User           = "#FFFFFF"
                Host           = "#A0A0A0"
                Key            = "#FFFFFF"
                Value          = "#EDEDED"
                Subtle         = "#666666"
                Good           = "#50E3C2"
                Warn           = "#F5A623"
                Bad            = "#FF0080"
                GitBranch      = "#FFFFFF"
                GitAhead       = "#50E3C2"
                GitBehind      = "#F5A623"
                GitModified    = "#F5A623"
                GitStaged      = "#50E3C2"
                GitUntracked   = "#666666"
                GitConflict    = "#FF0080"
                CPU            = "#FFFFFF"
                RAM            = "#EDEDED"
                Disk           = "#A0A0A0"
                GPU            = "#FFFFFF"
                Battery        = "#50E3C2"
                Network        = "#50E3C2"
                Language       = "#EDEDED"
                Framework      = "#FFFFFF"
                Database       = "#A0A0A0"
                Cloud          = "#FFFFFF"
                Editor         = "#EDEDED"
                Project        = "#EDEDED"
            }
        }
        'Catppuccin' {
            @{
                Name           = 'Catppuccin'
                Background     = ''
                Foreground     = "#CDD6F4"
                Primary        = "#89B4FA"
                Secondary      = "#94E2D5"
                Accent         = "#F5C2E7"
                Muted          = "#6C7086"
                Border         = "#45475A"
                BorderAccent   = "#89B4FA"
                Title          = "#CBA6F7"
                User           = "#CBA6F7"
                Host           = "#89B4FA"
                Key            = "#89B4FA"
                Value          = "#CDD6F4"
                Subtle         = "#6C7086"
                Good           = "#A6E3A1"
                Warn           = "#F9E2AF"
                Bad            = "#F38BA8"
                GitBranch      = "#CBA6F7"
                GitAhead       = "#A6E3A1"
                GitBehind      = "#F9E2AF"
                GitModified    = "#F9E2AF"
                GitStaged      = "#A6E3A1"
                GitUntracked   = "#6C7086"
                GitConflict    = "#F38BA8"
                CPU            = "#89B4FA"
                RAM            = "#CBA6F7"
                Disk           = "#94E2D5"
                GPU            = "#89B4FA"
                Battery        = "#A6E3A1"
                Network        = "#A6E3A1"
                Language       = "#CBA6F7"
                Framework      = "#89B4FA"
                Database       = "#94E2D5"
                Cloud          = "#89B4FA"
                Editor         = "#CBA6F7"
                Project        = "#CBA6F7"
            }
        }
        'TokyoNight' {
            @{
                Name           = 'TokyoNight'
                Background     = ''
                Foreground     = "#C0CAF5"
                Primary        = "#7AA2F7"
                Secondary      = "#BB9AF7"
                Accent         = "#7DCFFF"
                Muted          = "#565F89"
                Border         = "#3B4261"
                BorderAccent   = "#7AA2F7"
                Title          = "#7DCFFF"
                User           = "#7DCFFF"
                Host           = "#7AA2F7"
                Key            = "#7AA2F7"
                Value          = "#C0CAF5"
                Subtle         = "#565F89"
                Good           = "#9ECE6A"
                Warn           = "#E0AF68"
                Bad            = "#F7768E"
                GitBranch      = "#7DCFFF"
                GitAhead       = "#9ECE6A"
                GitBehind      = "#E0AF68"
                GitModified    = "#E0AF68"
                GitStaged      = "#9ECE6A"
                GitUntracked   = "#565F89"
                GitConflict    = "#F7768E"
                CPU            = "#7AA2F7"
                RAM            = "#7DCFFF"
                Disk           = "#BB9AF7"
                GPU            = "#7AA2F7"
                Battery        = "#9ECE6A"
                Network        = "#9ECE6A"
                Language       = "#7DCFFF"
                Framework      = "#7AA2F7"
                Database       = "#BB9AF7"
                Cloud          = "#7AA2F7"
                Editor         = "#7DCFFF"
                Project        = "#7DCFFF"
            }
        }
        'Nord' {
            @{
                Name           = 'Nord'
                Background     = ''
                Foreground     = "#D8DEE9"
                Primary        = "#88C0D0"
                Secondary      = "#81A1C1"
                Accent         = "#8FBCBB"
                Muted          = "#616E88"
                Border         = "#3B4252"
                BorderAccent   = "#88C0D0"
                Title          = "#8FBCBB"
                User           = "#8FBCBB"
                Host           = "#88C0D0"
                Key            = "#88C0D0"
                Value          = "#D8DEE9"
                Subtle         = "#616E88"
                Good           = "#A3BE8C"
                Warn           = "#EBCB8B"
                Bad            = "#BF616A"
                GitBranch      = "#8FBCBB"
                GitAhead       = "#A3BE8C"
                GitBehind      = "#EBCB8B"
                GitModified    = "#EBCB8B"
                GitStaged      = "#A3BE8C"
                GitUntracked   = "#616E88"
                GitConflict    = "#BF616A"
                CPU            = "#88C0D0"
                RAM            = "#8FBCBB"
                Disk           = "#81A1C1"
                GPU            = "#88C0D0"
                Battery        = "#A3BE8C"
                Network        = "#A3BE8C"
                Language       = "#8FBCBB"
                Framework      = "#88C0D0"
                Database       = "#81A1C1"
                Cloud          = "#88C0D0"
                Editor         = "#8FBCBB"
                Project        = "#8FBCBB"
            }
        }
        'Dracula' {
            @{
                Name           = 'Dracula'
                Background     = ''
                Foreground     = "#F8F8F2"
                Primary        = "#8BE9FD"
                Secondary      = "#BD93F9"
                Accent         = "#FF79C6"
                Muted          = "#6272A4"
                Border         = "#44475A"
                BorderAccent   = "#8BE9FD"
                Title          = "#FF79C6"
                User           = "#FF79C6"
                Host           = "#8BE9FD"
                Key            = "#8BE9FD"
                Value          = "#F8F8F2"
                Subtle         = "#6272A4"
                Good           = "#50FA7B"
                Warn           = "#F1FA8C"
                Bad            = "#FF5555"
                GitBranch      = "#FF79C6"
                GitAhead       = "#50FA7B"
                GitBehind      = "#F1FA8C"
                GitModified    = "#F1FA8C"
                GitStaged      = "#50FA7B"
                GitUntracked   = "#6272A4"
                GitConflict    = "#FF5555"
                CPU            = "#8BE9FD"
                RAM            = "#FF79C6"
                Disk           = "#BD93F9"
                GPU            = "#8BE9FD"
                Battery        = "#50FA7B"
                Network        = "#50FA7B"
                Language       = "#FF79C6"
                Framework      = "#8BE9FD"
                Database       = "#BD93F9"
                Cloud          = "#8BE9FD"
                Editor         = "#FF79C6"
                Project        = "#FF79C6"
            }
        }
    }
}

function Get-JEDThemeNames {
    [CmdletBinding()]
    [OutputType([string[]])]
    param()
    ,@('Ocean', 'Arctic', 'Vercel', 'Catppuccin', 'TokyoNight', 'Nord', 'Dracula')
}
