# Architecture

JEDashboard is organised as a single PowerShell module that dot-sources its
private helpers at import time and exposes a single public function
(`Invoke-Dashboard`, aliased to `inf`).

## Data flow

```
   user types:  inf --theme=TokyoNight --width 120
        |
        v
   Invoke-Dashboard (Public)            parses subcommand + flags
        |
        v
   New-JDDashboard (Private)            builds JDContext, runs detectors
        |   |   |   |   |
        |   |   |   |   +-- Get-JDEditorInfo
        |   |   |   +------ Get-JDCloudInfo
        |   |   +---------- Get-JDDatabaseInfo
        |   +-------------- Get-JDFrameworkInfo / Get-JDProjectInfo
        +------------------ Get-JDSystemInfo / Get-JDGitInfo / Get-JDLanguageInfo
        |
        v
   per-section writers (Write-JDIdentitySection, Write-JDSystemSection, ...)
        |
        v
   Render-JDDashboardBox                 width-aware box renderer
        |
        v
   ANSI-coloured string written to the host
```

## Caching

A single JSON file at
`%LOCALAPPDATA%\JEDashboard\cache.json` (or
`~/.cache/JEDashboard/cache.json` on Unix) stores detection results keyed
by detector and invalidated by TTL. Each call to `Invoke-JDCached` checks
an in-memory dictionary first, then the file, then runs the producer and
writes the result back through an atomic rename.

The default TTLs are:

| Detector | TTL |
|----------|-----|
| System   | 5 min |
| Git      | 15 s |
| Languages| 10 min |
| Frameworks / Project | 30 s |
| Databases / Cloud / Editors | 10 min |

## Layout

`JDLayout` is a small class that distributes rows across 1, 2, or 3
columns based on the effective terminal width. The orchestrator decides
how many columns to use and pushes rows in round-robin order. The box
renderer pads each column to the same width before joining them with a
three-space gutter.

## Theming

Themes are hashtables, not classes, so they can be cloned, overridden at
runtime, and serialised to JSON. `Get-JEDTheme` returns the built-in
table; the user config can supply a custom theme by name (the registry of
built-ins) or by replacing the theme hashtable directly via a plugin.

## Plugins

A plugin is a `.ps1` file in
`%USERPROFILE%\.config\jedashboard\plugins\\` that calls
`Add-JDPluginSection -Name ... -Title ... -Producer { ... }`. The
orchestrator runs the producer at render time and inserts the returned
strings as a new section after the requested anchor section.

## Extending

* **New theme**: copy an entry in `Private/Themes.ps1` and tweak the
  hex values. No other code change required.
* **New icon**: add a key to `$script:JDIcons` and a fallback to
  `$script:JDIconFallback` in `Private/Icons.ps1`.
* **New detector**: add a `Get-JD*Info` function under
  `Private/Detectors/`, register it in `New-JDDashboard`, and add a
  `Write-JD*Section` formatter in `Private/Render-Sections.ps1`.
