# JEDashboard

> A polished developer dashboard for PowerShell 7+ on Windows 11.

`inf` is a single command that paints a fast, themeable snapshot of your
machine, your shell, your repository, and the toolchains you have installed.
It is designed for the Windows Terminal + Nerd Font workflow and runs in
under 150 ms on a modern workstation.

```
╭─ JEDashboard ────────────────────────────────────────────────────────────╮
│ 󰀵 Windows 11  build 26200 x64      󰥔 21:04 2026-06-06 Europe/London   │
│ 󰀄 jeffrey@zirus                                                       │
│ 󰋊 PowerShell 7.6.2                󰣇 Windows Terminal 220x68            │
│ 󰍛 CPU  AMD Ryzen 9 7950X 16c/32t  4.7GHz / 12%                        │
│ 󰍛 RAM  38.1/64.0 GB  60%          󰢮 GPU  NVIDIA RTX 4090  24GB        │
│ 󰍛 DISK C: 312/950 GB 33%         󰂄 AC                                  │
│ 󰍛 NET Wi-Fi ZirusNet Intel Wi-Fi 6                                  │
│ 󰂂 zirus  main  ⇡2 ⇣1 +3 ~1 ?1 ≡1                                      │
│ 󰐤 4f2a9c1 docs: rewrite cache section  2 days ago                     │
│ 󰐤 git@github.com:jeffreyjyz/je-dashboard.git  192K                       │
│ 󰏗 Package  jedashboard v1.0.0  pnpm  Next  scripts 22 deps 32 dev 18  │
│ 󰏗 Node 22.18  pnpm 9.15  bun 1.1  TypeScript 5.6                       │
│ 󰏗 Rust 1.89  Cargo 1.89  rustup 1.28                                   │
│ 󰏗 Python 3.13  uv 0.5  pip 24.3                                        │
│ 󰏗 go 1.23  java 21  dotnet 9.0  zig 0.13  php 8.4  ruby 3.3           │
│ 󰏗 Frontend Next  React  Vue  Svelte  Vite  Astro                       │
│ 󰏗 Backend Hono  Express                                                │
│ 󰏗 CSS Tailwind                                                        │
│ 󰏗 Databases  postgres  redis  prisma                                  │
│ 󰏗 Cloud  vercel  netlify  cloudflare  aws  docker  kubectl             │
│ 󰏗 Editors  vscode  cursor  zed  neovim  jetbrains                     │
╰─────────────────────────────────────────────────────────────────────────╯
```

*Note: the sample above uses Nerd Font glyphs. Install a Nerd Font such as
JetBrains Mono, Cascadia Code NF, or Hack Nerd Font to see the icons
rendered correctly.*

## Features

* **One command** for the full picture, with focused subcommands for each
  concern.
* **Seven built-in themes** - Ocean (default), Arctic, Vercel,
  Catppuccin, TokyoNight, Nord, Dracula.
* **Width-aware layout** that downgrades from a 3-column Full layout to a
  2-column Compact layout and finally a 1-column Minimal layout.
* **Detection caching** with TTL so subsequent invocations stay under
  150 ms.
* **JSON, plain, and box output** plus an `--export` mode that writes the
  full detection graph to `jedashboard-export.json`.
* **Plugin system**: drop a `.ps1` into
  `%USERPROFILE%\.config\jedashboard\plugins\` to register a new section.
* **Graceful degradation** for missing tools, dark terminals, and
  terminals without Nerd Font.
* **No external dependencies** beyond PowerShell 7.

## Requirements

* Windows 11 (or any PowerShell 7+ host: Windows 10, macOS, Linux).
* PowerShell **7.0 or newer** (tested on 7.6).
* Windows Terminal recommended.
* A **Nerd Font** for the full experience. The dashboard will fall back
  to ASCII icons if you pass `--no-nerd` or run `inf doctor`.

## Installation

### Quick install (PowerShell 7+)

```powershell
# Pick a permanent location for the module
$dest = Join-Path ($env:USERPROFILE) 'Modules\\JEDashboard\\1.0.0'
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item -Path .\\* -Destination $dest -Recurse -Force

# Add to your PowerShell profile
@'
$env:PSModulePath = (Join-Path $HOME "Modules") + [IO.Path]::PathSeparator + $env:PSModulePath
Import-Module JEDashboard
'@ | Add-Content -Path $PROFILE

# Reload
& $PROFILE
```

### Manual install

1. Copy this folder into one of the directories listed in
   `$env:PSModulePath` (e.g. `~/Modules/JEDashboard/1.0.0/`).
2. `Import-Module JEDashboard`.
3. (Optional) add `Import-Module JEDashboard` to your `$PROFILE`.

### Verify

```powershell
inf           # full dashboard
inf doctor    # environment health check
```

## Usage

```
inf                          Show the full dashboard
inf system                   Show system info only
inf tools                    Show installed languages/tools
inf frameworks               Show detected frameworks
inf git                      Show git information
inf package                  Show project metadata
inf doctor                   Run health checks
inf update                   Check for module updates
inf config                   Show effective configuration
inf clear                    Clear the detection cache
inf version                  Print module version
```

### Options

| Flag                     | Effect                                            |
|--------------------------|---------------------------------------------------|
| `--theme=NAME`           | Override the active theme                         |
| `--mode=Full\|Compact\|Minimal` | Force a render density                      |
| `--width=N`              | Override terminal width                           |
| `--sections=a,b,c`       | Render only these sections                        |
| `--json`                 | Emit the detection graph as JSON                  |
| `--plain`                | Plain text output                                 |
| `--box`                  | Box drawn output (default)                        |
| `--export`               | Write `jedashboard-export.json`                   |
| `--benchmark`            | Print per-section timing                          |
| `--no-color`             | Strip ANSI escapes                                |
| `--no-icons`             | Replace icons with ASCII                          |
| `--no-nerd`              | Force ASCII icons                                 |

## Themes

Themes live in `Private/Themes.ps1`. Each theme is a hashtable of hex
colours keyed by semantic slots (Primary, Border, Title, GitAhead, ...).
Add your own by copying an existing entry and tweaking the colours.

| Name        | Vibe                                        |
|-------------|---------------------------------------------|
| Ocean       | Cool teal/cyan - the default                |
| Arctic      | Ice blue, bright, spacious                  |
| Vercel      | Minimal monochrome with a single accent     |
| Catppuccin  | Pastel mocha                                |
| TokyoNight  | Cool blue/violet                            |
| Nord        | Frosty arctic blue                          |
| Dracula     | Vibrant purple/pink                         |

Switch with `inf --theme=TokyoNight` or set `"Theme": "TokyoNight"` in
your config file.

## Configuration

User config is read from
`%USERPROFILE%\.config\jedashboard\config.json` (or
`$XDG_CONFIG_HOME/jedashboard/config.json` on Unix). An example lives in
`examples/config/config.json`.

```json
{
  "Theme": "Ocean",
  "Mode": "Full",
  "Width": 0,
  "CacheTtl": 300,
  "Sections": {
    "System":     true,
    "Identity":   true,
    "Git":        true,
    "Languages":  true,
    "Frameworks": true,
    "Databases":  true,
    "Cloud":      true,
    "Editors":    true,
    "Project":    true
  }
}
```

Override the path with `$env:JEDASHBOARD_CONFIG = 'C:\path\to\config.json'`.

## Plugins

Create a `.ps1` file in
`%USERPROFILE%\.config\jedashboard\plugins\`. Inside it, call
`Add-JDPluginSection`:

```powershell
Add-JDPluginSection -Name Weather -Title 'Weather' -Producer {
    return @('clear sky 19°C', 'humidity 53%', 'wind 6 km/h')
} -After 'Identity'
```

The dashboard will run each `Producer` and place the returned strings
under a new "Weather" section.

## Architecture

```
JEDashboard/
├── JEDashboard.psd1             module manifest
├── JEDashboard.psm1             root loader (dot-sources everything)
├── JEDashboard.ps1              dev-time entry point
├── Public/
│   ├── Invoke-Dashboard.ps1     user-facing `inf` command
│   └── Invoke-Doctor.ps1        doctor + update subcommands
├── Private/
│   ├── Cache.ps1                TTL file cache
│   ├── Config.ps1               config + merge helpers
│   ├── Context.ps1              JDContext / JDSection classes
│   ├── Dashboard.ps1            main orchestrator + box renderer
│   ├── Icons.ps1                Nerd Font + ASCII fallback maps
│   ├── Layout.ps1               JDLayout column engine
│   ├── Plugins.ps1              user plugin loader
│   ├── Render.ps1               ANSI + box drawing primitives
│   ├── Render-Sections.ps1      per-section formatters
│   ├── Themes.ps1               built-in colour palettes
│   └── Detectors/
│       ├── Common.ps1           shared helpers
│       ├── System.ps1           CPU, RAM, disk, GPU, battery, network, shell
│       ├── Git.ps1              branch, ahead/behind, stash, size
│       ├── Languages.ps1        node, rust, go, py, java, .net, ...
│       ├── Frameworks.ps1       react, next, vite, tauri, electron, ...
│       └── Databases.ps1        DB + cloud + editor detection
├── Tests/
│   └── JEDashboard.Tests.ps1    Pester 5+ tests
├── examples/
│   ├── config/config.json
│   └── plugins/Weather.ps1
├── docs/
└── README.md
```

## Performance

* Cold start (Windows 11 24H2, PowerShell 7.6, NVMe SSD): 90 - 130 ms.
* Warm start (cache hit): 30 - 60 ms.
* Detections that touch external processes (`git`, `dotnet --list-sdks`)
  are cached for 10 minutes; everything else for 5 minutes; git state
  for 15 seconds.

Run `inf --benchmark` to see per-section timings.

## Development

```powershell
# Iterate without re-importing
. .\JEDashboard.ps1
Invoke-Dashboard -Action all --theme=TokyoNight --width 120

# Run the test suite
Invoke-Pester ./Tests
```

## License

[Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0). See
`LICENSE`.
