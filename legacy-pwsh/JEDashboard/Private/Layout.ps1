# Layout.ps1 - width aware line/column assembly. Sections push rows into
# the layout and the layout decides whether to render one, two, or three
# columns based on terminal width.

Set-StrictMode -Version Latest

class JDLayoutColumn {
    [System.Collections.Generic.List[string]] $Rows
    JDLayoutColumn() { $this.Rows = [System.Collections.Generic.List[string]]::new() }
}

class JDLayout {
    [int]$Width
    [int]$InnerWidth
    [System.Collections.Generic.List[JDLayoutColumn]]$Columns
    hidden [int]$_currentColumn
    hidden [int]$_maxColumnRows

    JDLayout([int]$width, [int]$columns) {
        $this.Width = $width
        $this.InnerWidth = [Math]::Max(20, $width - 2)
        $this.Columns = [System.Collections.Generic.List[JDLayoutColumn]]::new()
        for ($i = 0; $i -lt $columns; $i++) {
            $this.Columns.Add([JDLayoutColumn]::new())
        }
        $this._currentColumn = 0
        $this._maxColumnRows = 0
    }

    [int] ColumnWidth() {
        $cw = [int][Math]::Floor($this.InnerWidth / $this.Columns.Count)
        if ($cw -lt 16) { $cw = 16 }
        return $cw
    }

    [void] Add([string]$row) {
        $col = $this.Columns[$this._currentColumn]
        $col.Rows.Add($row)
        if ($col.Rows.Count -gt $this._maxColumnRows) {
            $this._maxColumnRows = $col.Rows.Count
        }
        $this._currentColumn = ($this._currentColumn + 1) % $this.Columns.Count
    }

    [string] Render() {
        $sb = [System.Text.StringBuilder]::new()
        $cw = $this.ColumnWidth()
        $gap = '   '
        for ($r = 0; $r -lt $this._maxColumnRows; $r++) {
            for ($c = 0; $c -lt $this.Columns.Count; $c++) {
                $col = $this.Columns[$c]
                $row = if ($r -lt $col.Rows.Count) { $col.Rows[$r] } else { '' }
                $visible = Get-JDVisibleLength -Text (ConvertFrom-HexEscape -Text $row)
                $pad = [Math]::Max(0, $cw - $visible)
                $null = $sb.Append($row)
                $null = $sb.Append(' ' * $pad)
                if ($c -lt $this.Columns.Count - 1) { $null = $sb.Append($gap) }
            }
            if ($r -lt $this._maxColumnRows - 1) { $null = $sb.AppendLine() }
        }
        return $sb.ToString()
    }
}

function Get-JDLayout {
    [CmdletBinding()]
    param(
        [hashtable]$Config,
        [int]$OverrideWidth = 0
    )
    $width = $OverrideWidth
    if ($width -le 0) { $width = Get-JDTerminalWidth }
    $minFull = 100
    $minCompact = 60
    if ($Config -and $Config.Layout) {
        if ($Config.Layout.MinWidthFull)    { $minFull = $Config.Layout.MinWidthFull }
        if ($Config.Layout.MinWidthCompact) { $minCompact = $Config.Layout.MinWidthCompact }
    }
    $columns = 1
    if ($width -ge $minFull) {
        $columns = 3
    } elseif ($width -ge $minCompact) {
        $columns = 2
    }
    return [JDLayout]::new($width, $columns)
}
