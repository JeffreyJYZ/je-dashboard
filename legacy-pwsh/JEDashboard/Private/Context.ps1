# Context.ps1 - PowerShell classes that act as the shared context between
# detectors and the renderer. One class per concept keeps the data model
# small and easy to reason about.

Set-StrictMode -Version Latest

class JDSection {
    [string]$Name
    [string]$Title
    [System.Collections.Generic.List[string]]$Lines
    [int]$Order

    JDSection([string]$name, [string]$title) {
        $this.Name = $name
        $this.Title = $title
        $this.Lines = [System.Collections.Generic.List[string]]::new()
    }

    [void] Add([string]$line) {
        if (-not [string]::IsNullOrEmpty($line)) { $this.Lines.Add($line) }
    }
}

class JDContext {
    [hashtable]$Config
    [hashtable]$Theme
    [int]$Width
    [string]$Cwd
    [string]$Username
    [string]$Hostname
    [System.Collections.Generic.Dictionary[string, JDSection]]$Sections
    [System.Collections.Generic.Dictionary[string, object]]$Data
    [System.Collections.Generic.Dictionary[string, double]]$Timings
    [System.Collections.Generic.List[string]]$Warnings
    [string]$Error

    JDContext([hashtable]$config, [hashtable]$theme, [int]$width) {
        $this.Config = $config
        $this.Theme  = $theme
        $this.Width  = $width
        $this.Sections = [System.Collections.Generic.Dictionary[string, JDSection]]::new()
        $this.Data     = [System.Collections.Generic.Dictionary[string, object]]::new()
        $this.Timings  = [System.Collections.Generic.Dictionary[string, double]]::new()
        $this.Warnings = [System.Collections.Generic.List[string]]::new()
    }

    [JDSection] Section([string]$name, [string]$title) {
        if ($this.Sections.ContainsKey($name)) { return $this.Sections[$name] }
        $s = [JDSection]::new($name, $title)
        $this.Sections[$name] = $s
        return $s
    }

    [void] SetData([string]$key, [object]$value) {
        $this.Data[$key] = $value
    }

    [object] GetData([string]$key) {
        if ($this.Data.ContainsKey($key)) { return $this.Data[$key] }
        return $null
    }

    [void] Time([string]$name, [scriptblock]$block) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            & $block
        } catch {
            # swallow; the test still wants the timing recorded
        } finally {
            $sw.Stop()
            $this.Timings[$name] = $sw.Elapsed.TotalMilliseconds
        }
    }

    [void] Warn([string]$message) {
        $this.Warnings.Add($message)
    }
}
