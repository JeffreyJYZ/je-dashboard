#requires -Version 7.0
# Pester 5+ test for the layout engine.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:Config = Get-JDConfig

    Describe 'JDLayoutColumn' {
        It 'starts with an empty row list' {
            $col = [JDLayoutColumn]::new()
            $col.Rows.Count | Should -Be 0
        }
    }

    Describe 'JDLayout' {
        It 'creates the requested number of columns' {
            [JDLayout]::new(120, 3).Columns.Count | Should -Be 3
            [JDLayout]::new(120, 2).Columns.Count | Should -Be 2
            [JDLayout]::new(120, 1).Columns.Count | Should -Be 1
        }
        It 'computes a non-zero inner width' {
            [JDLayout]::new(120, 2).InnerWidth | Should -BeGreaterThan 0
        }
        It 'falls back to 20px minimum' {
            [JDLayout]::new(5, 1).InnerWidth | Should -BeGreaterOrEqual 20
        }
        It 'ColumnWidth returns at least 16' {
            [JDLayout]::new(40, 10).ColumnWidth() | Should -BeGreaterOrEqual 16
        }
        It 'Add() distributes rows round-robin' {
            $l = [JDLayout]::new(120, 2)
            $l.Add('A')
            $l.Add('B')
            $l.Add('C')
            $l.Columns[0].Rows[0] | Should -Be 'A'
            $l.Columns[1].Rows[0] | Should -Be 'B'
            $l.Columns[0].Rows[1] | Should -Be 'C'
        }
        It 'Render() joins rows across columns' {
            $l = [JDLayout]::new(60, 2)
            $l.Add('left1')
            $l.Add('right1')
            $r = $l.Render()
            $r | Should -Match 'left1'
            $r | Should -Match 'right1'
        }
        It 'Render() pads rows to column width' {
            $l = [JDLayout]::new(120, 1)
            $l.Add('short')
            $r = $l.Render()
            $visible = Get-JDVisibleLength -Text $r
            $visible | Should -BeGreaterThan 5
        }
        It 'survives uneven row counts' {
            $l = [JDLayout]::new(120, 3)
            $l.Add('a')
            $l.Add('b')
            $l.Add('c')
            $l.Add('d')
            $r = $l.Render()
            $r | Should -Match 'a'
            $r | Should -Match 'd'
        }
    }

    Describe 'Get-JDLayout' {
        It 'picks 3 columns above MinWidthFull' {
            (Get-JDLayout -Config $script:Config -OverrideWidth 120).Columns.Count | Should -Be 3
        }
        It 'picks 2 columns between MinWidthCompact and MinWidthFull' {
            (Get-JDLayout -Config $script:Config -OverrideWidth 80).Columns.Count | Should -Be 2
        }
        It 'picks 1 column below MinWidthCompact' {
            (Get-JDLayout -Config $script:Config -OverrideWidth 40).Columns.Count | Should -Be 1
        }
        It 'uses terminal width when OverrideWidth is 0' {
            (Get-JDLayout -Config $script:Config -OverrideWidth 0).Width | Should -BeGreaterOrEqual 1
        }
        It 'respects custom MinWidthFull override' {
            $cfg = $script:Config.Clone()
            $cfg.Layout.MinWidthFull = 200
            (Get-JDLayout -Config $cfg -OverrideWidth 150).Columns.Count | Should -Be 2
        }
        It 'respects custom MinWidthCompact override' {
            $cfg = $script:Config.Clone()
            $cfg.Layout.MinWidthCompact = 100
            (Get-JDLayout -Config $cfg -OverrideWidth 80).Columns.Count | Should -Be 1
        }
    }
}
