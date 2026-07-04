# Render.ps1 - terminal output helpers. Centralises ANSI escape code
# generation, box drawing, and safe text measurement so individual sections
# never have to know about the wire format.

Set-StrictMode -Version Latest

$script:JDBoxChars = [ordered]@{
    TopLeft      = [char]0x256D
    TopRight     = [char]0x256E
    BottomLeft   = [char]0x2570
    BottomRight  = [char]0x256F
    Horizontal   = [char]0x2500
    Vertical     = [char]0x2502
    TeeDown      = [char]0x252C
    TeeUp        = [char]0x2534
    TeeRight     = [char]0x251C
    TeeLeft      = [char]0x2524
    Cross        = [char]0x253C
    DoubleT      = [char]0x2565
    DoubleB      = [char]0x2568
    DoubleL      = [char]0x2563
    DoubleR      = [char]0x2564
    ArcTop       = [char]0x256D
    ArcBottom    = [char]0x256F
}

$script:JDEmojiWidth = @{
    # characters that are double-width on terminals. Nerd Font glyphs in
    # the Private Use Area are generally treated as single width by
    # terminal emulators so we err on the side of single.
    Default      = 1
}

function ConvertTo-JDAnsiColor {
    [CmdletBinding()]
    param(
        [Parameter()][string]$Hex,
        [Parameter()][string]$Style = 'fg'
    )
    if ([string]::IsNullOrEmpty($Hex)) { return '' }
    $hex = $Hex.TrimStart('#')
    if ($hex.Length -ne 6) { return '' }
    $r = [Convert]::ToInt32($hex.Substring(0,2), 16)
    $g = [Convert]::ToInt32($hex.Substring(2,2), 16)
    $b = [Convert]::ToInt32($hex.Substring(4,2), 16)
    if ($Style -eq 'bg') {
        return "`e[48;2;${r};${g};${b}m"
    }
    return "`e[38;2;${r};${g};${b}m"
}

function ConvertFrom-HexEscape {
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    # Expand any literal `\u{xxxx}` or `\uXXXX` sequences in a string into
    # real Unicode characters. The Nerd Font icon map uses these literals
    # so the file is human readable.
    $pattern = '\\u\{([0-9A-Fa-f]+)\}|\\u([0-9A-Fa-f]{4,6})'
    return [System.Text.RegularExpressions.Regex]::Replace(
        $Text,
        $pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{
            param($m)
            $hex = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
            return [char][Convert]::ToInt32($hex, 16)
        }
    )
}

function Get-JDVisibleLength {
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    if ([string]::IsNullOrEmpty($Text)) { return 0 }
    $expanded = ConvertFrom-HexEscape -Text $Text
    $noAnsi = [System.Text.RegularExpressions.Regex]::Replace(
        $expanded,
        "`e\[[0-9;]*m",
        ''
    )
    $length = 0
    $enumerator = [System.Globalization.StringInfo]::GetTextElementEnumerator($noAnsi)
    while ($enumerator.MoveNext()) {
        $element = [string]$enumerator.Current
        $first = [int][char]$element[0]
        if ($first -ge 0x1100 -and
            (($first -le 0x115F) -or
             ($first -ge 0x2E80 -and $first -le 0x303E) -or
             ($first -ge 0x3041 -and $first -le 0x33FF) -or
             ($first -ge 0x3400 -and $first -le 0x4DBF) -or
             ($first -ge 0x4E00 -and $first -le 0x9FFF) -or
             ($first -ge 0xA000 -and $first -le 0xA4CF) -or
             ($first -ge 0xAC00 -and $first -le 0xD7A3) -or
             ($first -ge 0xF900 -and $first -le 0xFAFF) -or
             ($first -ge 0xFE30 -and $first -le 0xFE4F) -or
             ($first -ge 0xFF00 -and $first -le 0xFF60) -or
             ($first -ge 0xFFE0 -and $first -le 0xFFE6) -or
             ($first -ge 0x20000 -and $first -le 0x2FFFD) -or
             ($first -ge 0x30000 -and $first -le 0x3FFFD))) {
            $length += 2
        } else {
            $length += 1
        }
    }
    return $length
}

function Format-JDColor {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter()][string]$Color,
        [Parameter()][hashtable]$Theme
    )
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    $text = ConvertFrom-HexEscape -Text $Text
    $noColor = [bool]$script:JDNoColor
    if ($Theme -and $Theme.ContainsKey('NoColor') -and $Theme.NoColor) { $noColor = $true }
    if ($env:NO_COLOR) { $noColor = $true }
    if ($noColor -or [string]::IsNullOrEmpty($Color)) { return $text }
    $c = ConvertTo-JDAnsiColor -Hex $Color
    return "$c$text`e[0m"
}

function Get-JDTerminalWidth {
    [CmdletBinding()]
    param()
    try {
        $w = [Console]::WindowWidth
        if ($w -gt 0) { return [int]$w }
    } catch {}
    try {
        $w = $Host.UI.RawUI.WindowSize.Width
        if ($w -gt 0) { return [int]$w }
    } catch {}
    return 100
}

function Get-JDBoxChars {
    [CmdletBinding()]
    param()
    return $script:JDBoxChars
}

function New-JDBox {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][hashtable]$Theme,
        [int]$Width = 0,
        [string[]]$Lines = @(),
        [switch]$Compact
    )

    if ($Width -le 0) { $Width = Get-JDTerminalWidth }
    $innerWidth = [Math]::Max(20, $Width - 2)
    $titleExpanded = ConvertFrom-HexEscape -Text $Title
    $titleLen = Get-JDVisibleLength -Text $titleExpanded
    $titlePad = [Math]::Max(0, $innerWidth - $titleLen - 2)
    $leftPad  = ' '
    $rightPad = ' ' * $titlePad

    $border = $Theme.Border
    $borderAccent = $Theme.BorderAccent
    $topLeft  = [string]$script:JDBoxChars.TopLeft
    $topRight = [string]$script:JDBoxChars.TopRight
    $botLeft  = [string]$script:JDBoxChars.BottomLeft
    $botRight = [string]$script:JDBoxChars.BottomRight
    $h = [string]$script:JDBoxChars.Horizontal
    $v = [string]$script:JDBoxChars.Vertical

    $topAccent = Format-JDColor -Text $topLeft -Color $borderAccent
    $topLine  = Format-JDColor -Text ($h * ($innerWidth - $titleLen - 1)) -Color $border
    $titleC   = Format-JDColor -Text $titleExpanded -Color $Theme.Title
    $topRC    = Format-JDColor -Text $topRight -Color $borderAccent
    $top      = $topAccent + $topLine + $leftPad + $titleC + $rightPad + $topRC
    $bottom   = (Format-JDColor -Text $botLeft -Color $borderAccent) + (Format-JDColor -Text ($h * $innerWidth) -Color $border) + (Format-JDColor -Text $botRight -Color $borderAccent)

    $sb = [System.Text.StringBuilder]::new()
    $null = $sb.AppendLine($top)
    if ($Lines -and $Lines.Count -gt 0) {
        foreach ($line in $Lines) {
            $clean = ConvertFrom-HexEscape -Text $line
            $len = Get-JDVisibleLength -Text $clean
            $pad = [Math]::Max(0, $innerWidth - $len - 1)
            $lineOut = (Format-JDColor -Text $v -Color $border) + ' ' + $line + (' ' * $pad) + (Format-JDColor -Text $v -Color $border)
            $null = $sb.AppendLine($lineOut)
        }
    }
    $null = $sb.AppendLine($bottom)
    return $sb.ToString().TrimEnd("`r", "`n")
}

function New-JDLine {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][hashtable]$Theme,
        [int]$Width = 0
    )
    if ($Width -le 0) { $Width = Get-JDTerminalWidth }
    $clean = ConvertFrom-HexEscape -Text $Content
    $len = Get-JDVisibleLength -Text $clean
    $pad = [Math]::Max(0, $Width - $len - 2)
    $v = [string]$script:JDBoxChars.Vertical
    $border = $Theme.Border
    return (Format-JDColor -Text $v -Color $border) + ' ' + $Content + (' ' * $pad) + (Format-JDColor -Text $v -Color $border)
}

function New-JDKeyValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Key,
        [Parameter()][string]$Value = '',
        [Parameter()][string]$KeyColor,
        [Parameter()][string]$ValueColor,
        [Parameter()][string]$Icon,
        [Parameter()][string]$IconColor,
        [Parameter()][hashtable]$Theme
    )

    $iconSpan = ''
    if ($Icon) {
        $ic = if ($IconColor) { $IconColor } elseif ($Theme) { $Theme.Accent } else { '' }
        $iconSpan = (Format-JDColor -Text $Icon -Color $ic) + ' '
    }
    $kc = if ($KeyColor) { $KeyColor } elseif ($Theme) { $Theme.Key } else { '' }
    $vc = if ($ValueColor) { $ValueColor } elseif ($Theme) { $Theme.Value } else { '' }
    $valueSpan = ''
    if ($Value) {
        $valueSpan = ' ' + (Format-JDColor -Text $Value -Color $vc)
    }
    return $iconSpan + (Format-JDColor -Text $Key -Color $kc) + $valueSpan
}

function Reset-JDColor {
    [CmdletBinding()]
    param()
    return "`e[0m"
}
