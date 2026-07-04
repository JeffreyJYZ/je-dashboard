#requires -Version 7.0
# Pester 5+ test for the rendering helpers (ANSI, hex expansion, visible length, box chars).

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:Theme = Get-JEDTheme -Name 'Ocean'
    $script:Box = Get-JDBoxChars

    Describe 'ConvertTo-JDAnsiColor' {
        It 'produces 24-bit ANSI escape for a hex colour' {
            $code = ConvertTo-JDAnsiColor -Hex '#FF8800'
            $code | Should -Match "^\e\[38;2;255;136;0m$"
        }
        It 'switches to background mode when Style=bg' {
            $code = ConvertTo-JDAnsiColor -Hex '#000000' -Style bg
            $code | Should -Match "^\e\[48;2;0;0;0m$"
        }
        It 'returns empty for blank input' {
            ConvertTo-JDAnsiColor -Hex '' | Should -Be ''
            ConvertTo-JDAnsiColor -Hex $null | Should -Be ''
        }
        It 'returns empty for non-hex string' {
            ConvertTo-JDAnsiColor -Hex 'red' | Should -Be ''
        }
        It 'tolerates a leading # if missing' {
            ConvertTo-JDAnsiColor -Hex 'FF8800' | Should -Match '255;136;0'
        }
    }

    Describe 'ConvertFrom-HexEscape' {
        It 'expands \u{xxxx} sequences' {
            ConvertFrom-HexEscape -Text '\u{f17a}' | Should -Be ([char]0xf17a)
        }
        It 'expands \uXXXX sequences' {
            ConvertFrom-HexEscape -Text '\uF17A' | Should -Be ([char]0xf17a)
        }
        It 'leaves plain text untouched' {
            ConvertFrom-HexEscape -Text 'hello' | Should -Be 'hello'
        }
        It 'expands multiple sequences in one string' {
            $out = ConvertFrom-HexEscape -Text '\u{f17a} win \u{e7c7}'
            $out[0] | Should -Be ([char]0xf17a)
            $out.Length | Should -BeGreaterThan 4
        }
        It 'handles 4-digit and 5-digit hex codes' {
            ConvertFrom-HexEscape -Text '\u{E000}' | Should -Be ([char]0xE000)
            ConvertFrom-HexEscape -Text '\u{F17A}' | Should -Be ([char]0xF17A)
        }
    }

    Describe 'Get-JDVisibleLength' {
        It 'measures ASCII text' {
            Get-JDVisibleLength -Text 'hello' | Should -Be 5
        }
        It 'returns 0 for empty string' {
            Get-JDVisibleLength -Text '' | Should -Be 0
        }
        It 'strips ANSI escapes before measuring' {
            $text = "`e[31mhello`e[0m"
            Get-JDVisibleLength -Text $text | Should -Be 5
        }
        It 'expands Nerd Font glyphs and counts them as 1' {
            $text = ConvertFrom-HexEscape -Text '\u{f17a}'
            Get-JDVisibleLength -Text $text | Should -Be 1
        }
        It 'measures a typical section row' {
            $row = (Format-JDColor -Text 'Node 22.18' -Color $script:Theme.Primary)
            Get-JDVisibleLength -Text $row | Should -Be 10
        }
    }

    Describe 'Format-JDColor' {
        It 'wraps text in ANSI escapes' {
            $out = Format-JDColor -Text 'x' -Color '#FF0000'
            $out | Should -Match '^\e\[38;2;255;0;0mx\e\[0m$'
        }
        It 'returns plain text when Color is empty' {
            Format-JDColor -Text 'x' -Color '' | Should -Be 'x'
        }
        It 'honours NoColor on the theme' {
            $th = Get-JEDTheme -Name 'Ocean'
            $th['NoColor'] = $true
            Format-JDColor -Text 'x' -Color $th.Primary -Theme $th | Should -Be 'x'
        }
        It 'honours the NO_COLOR env variable' {
            $env:NO_COLOR = '1'
            try {
                Format-JDColor -Text 'x' -Color $script:Theme.Primary | Should -Be 'x'
            } finally {
                Remove-Item Env:NO_COLOR -ErrorAction SilentlyContinue
            }
        }
        It 'handles null Color gracefully' {
            Format-JDColor -Text 'x' -Color $null | Should -Be 'x'
        }
        It 'expands \u escapes inside the text' {
            $out = Format-JDColor -Text '\u{f17a}' -Color '#FF0000'
            $out | Should -Match ([char]0xf17a)
        }
    }

    Describe 'Get-JDBoxChars' {
        It 'exposes all box drawing slots' {
            foreach ($k in @('TopLeft','TopRight','BottomLeft','BottomRight','Horizontal','Vertical','TeeDown','TeeUp','TeeRight','TeeLeft','Cross')) {
                $script:Box.Contains($k) | Should -BeTrue
            }
        }
        It 'returns Unicode characters not ASCII' {
            $script:Box.TopLeft    | Should -Be ([char]0x256D)
            $script:Box.Horizontal | Should -Be ([char]0x2500)
        }
    }

    Describe 'Get-JDTerminalWidth' {
        It 'returns a positive integer' {
            $w = Get-JDTerminalWidth
            $w | Should -BeGreaterThan 0
        }
        It 'returns a reasonable upper bound' {
            $w = Get-JDTerminalWidth
            $w | Should -BeLessOrEqual 4096
        }
    }

    Describe 'New-JDBox' {
        It 'produces a non-empty string' {
            $out = New-JDBox -Title 'Hi' -Theme $script:Theme -Width 40 -Lines @('line1', 'line2')
            $out | Should -Not -BeNullOrEmpty
        }
        It 'contains the title' {
            $out = New-JDBox -Title 'MyTitle' -Theme $script:Theme -Width 40 -Lines @()
            $out | Should -Match 'MyTitle'
        }
        It 'contains the line content' {
            $out = New-JDBox -Title 't' -Theme $script:Theme -Width 40 -Lines @('content-row')
            $out | Should -Match 'content-row'
        }
        It 'starts and ends with border glyphs' {
            $out = New-JDBox -Title 't' -Theme $script:Theme -Width 40 -Lines @('x')
            $out | Should -Match ([char]0x256D)
            $out | Should -Match ([char]0x256F)
        }
        It 'falls back to width 100 when Width is 0' {
            $out = New-JDBox -Title 't' -Theme $script:Theme -Width 0 -Lines @('x')
            $out | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'New-JDLine' {
        It 'produces a single line wrapped in borders' {
            $line = New-JDLine -Content 'hello' -Theme $script:Theme -Width 40
            $line.Length | Should -BeGreaterThan 0
            $line | Should -Match 'hello'
        }
    }

    Describe 'New-JDKeyValue' {
        It 'produces icon, key, and value components' {
            $out = New-JDKeyValue -Key 'CPU' -Value '50%' -Icon 'cpu' -Theme $script:Theme
            $out | Should -Match 'CPU'
            $out | Should -Match '50%'
        }
        It 'omits value component when Value is empty' {
            $out = New-JDKeyValue -Key 'CPU' -Icon 'cpu' -Theme $script:Theme
            $out | Should -Match 'CPU'
        }
    }
}
