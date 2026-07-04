# JEDashboard v2.0 — Rust Architecture

## Workspace Layout

```
jed2-rust/
├── Cargo.toml                  # workspace root
├── rust-toolchain.toml         # stable, clippy, rustfmt, cross targets
├── .gitignore
├── crates/
│   ├── jedashboard-cli/        # CLI entry point (jed, jedashboard bins)
│   ├── jedashboard-core/       # orchestrator, shared types, engine
│   ├── jedashboard-detect/     # trait-based detection system
│   ├── jedashboard-render/     # ratatui+crossterm rendering
│   ├── jedashboard-config/     # config loading, merge, validation
│   ├── jedashboard-cache/      # TTL cache with disk persistence
│   ├── jedashboard-plugin/     # trait-based plugin API
│   └── jedashboard-doctor/     # health checks and diagnostics
├── tests/                      # integration tests
├── docs/                       # documentation
└── legacy-pwsh/                # original PowerShell source
```

## Crate Dependency Graph

```
jedashboard-cli
  ├── jedashboard-core
  ├── jedashboard-doctor
  ├── jedashboard-config
  ├── jedashboard-cache
  └── clap, tokio, tracing-subscriber, anyhow

jedashboard-core
  ├── jedashboard-config
  ├── jedashboard-detect
  ├── jedashboard-render
  ├── jedashboard-cache
  └── jedashboard-plugin

jedashboard-doctor
  ├── jedashboard-core
  ├── jedashboard-config
  ├── jedashboard-render
  └── which, sysinfo

jedashboard-detect        standalone (traits + detectors)
jedashboard-render        standalone (themes, icons, widgets, layout)
jedashboard-config        standalone (serialization, merge)
jedashboard-cache         standalone (file-backed TTL)
jedashboard-plugin        standalone (trait API)
```

## Crate Responsibilities

### jedashboard-cli
- Binary entry points: `jed`, `jedashboard`
- CLI argument parsing via clap derive
- Subcommands: dashboard, doctor, config, cache, plugins, version, help
- Flags: `--theme`, `--mode`, `--width`, `--no-color`, `--no-icons`, `--json`, `--plain`, `--benchmark`, `-r`/`--refresh`, `--sections`
- Tracing subscriber initialization
- Applies CLI overrides to config

### jedashboard-core
- `DashboardEngine` — orchestrates detection, formatting, rendering
- `DashboardOutput`, `SectionOutput` — serializable output types
- `types` module — shared enums: `ColorRole`, `Shell`, `Terminal`, `Platform`, `Icon`, `Section`, `DashboardContext`, `OutputMode`
- Formats detection results into section lines
- Delegates layout rendering to `jedashboard-render`
- Delegates plugin execution to `jedashboard-plugin`

### jedashboard-detect
- `Detector` trait — every detector implements `meta()` + `detect()`
- `DetectionCache` — shared key-value cache passed to detectors
- `DetectionResult`, `Detection` — output types
- `Scheduler` — runs detectors concurrently via `tokio::spawn` with `Arc<dyn Detector>`
- `SchedulerConfig` — max concurrency, per-detector timeout, total timeout
- Built-in detectors (8+):
  - `SystemDetector` — OS, kernel, username, hostname, uptime, CPU, memory, disks, shell, terminal, arch
  - `GitDetector` — branch, ahead/behind, status, stash, last commit, remote, repo size
  - `GitHubDetector` — user, repo counts (via `gh` CLI)
  - `LanguagesDetector` — node, npm, pnpm, yarn, bun, deno, rustc, cargo, rustup, gcc, g++, clang, go, python, pip, java, javac, dotnet, zig, php, ruby, perl
  - `FrameworksDetector` — project type, package.json frameworks, Cargo.toml, go.mod, pyproject.toml, .csproj
  - `DatabasesDetector` — psql, mysql, mariadb, sqlite3, mongod, mongosh, redis-cli, cloud CLIs, editors
  - `AiDetector` — OpenAI, Anthropic, Google AI, Cohere, HuggingFace, Ollama, Mistral, GitHub Models
  - `VercelDetector` — account, current project

### jedashboard-render
- `themes` — 7 built-in color palettes (Ocean, Arctic, Vercel, Catppuccin, TokyoNight, Nord, Dracula)
- `icons` — Nerd Font codepoint map with ASCII fallbacks (~70 icons)
- `widgets` — ratatui widgets: `render_dashboard`, `render_card`, `kv_line`, `render_table`, `render_compact`
- `layout` — responsive 1/2/3-column layout engine
- `hex_to_color`, `visible_length` — utilities

### jedashboard-config
- `Config` struct with all settings (theme, mode, width, sections, plugins, cache TTL, etc.)
- `Defaults` — built-in default configuration
- `deep_merge` — recursive JSON merge for user overrides
- TOML and JSON config file support
- Config path discovery (XDG on Linux, %APPDATA% on Windows)
- `JEDASHBOARD_CONFIG` env var override

### jedashboard-cache
- `Cache` struct — in-memory HashMap + JSON disk persistence
- TTL-based expiry (configurable per-key)
- `get`, `set`, `set_with_ttl`, `get_or_compute`, `clear`
- Atomic writes (write to .tmp, rename)
- `default_cache_dir()` — platform-appropriate cache location
- Corrupt file recovery (rebuilds on parse failure)

### jedashboard-plugin
- `Plugin` trait — `id()`, `name()`, `version()`, `execute(&PluginContext) -> PluginResult`
- `PluginRegistry` — collection of loaded plugins
- `PluginContext` — working dir, home dir, config dir, arbitrary data
- Design for future WASM support (trait remains same, runtime selects native or wasmtime)

### jedashboard-doctor
- `HealthCheck` — name, status (Pass/Warn/Fail), message, recommendation
- Checks: runtime version, OS, Nerd Font presence, terminal, git availability, cache directory writability, config validation

## Architecture Rules (all enforced)

1. Detection never renders UI — `jedashboard-detect` has zero render dependencies
2. Rendering never performs detection — `jedashboard-render` has zero detect dependencies
3. Config never depends on rendering — `jedashboard-config` has zero render dependencies
4. Plugins communicate through traits only — `Plugin` trait is the sole interface
5. All modules unit-testable — each crate has `#[cfg(test)] mod tests`
6. Platform-specific code isolated — `#[cfg(target_os)]` in detect system module
7. External process execution abstracted — `common::run_command`, `command_exists`, `get_tool_version`
8. No global mutable state — all state in structs
9. No `unwrap()` in production paths — discouraged via `#[deny(clippy::unwrap_used)]`
10. Clippy clean — `#[deny(clippy::all, clippy::pedantic, clippy::nursery, clippy::cargo)]`

## Refactoring Opportunities Found in PowerShell

| Issue | PowerShell | Rust Solution |
|---|---|---|
| Sequential detection | `detect X; wait; detect Y; wait` | `tokio::spawn` all detectors concurrently |
| Global mutable state | `$script:JDNoColor`, `$script:JDUseFallback` | Config struct passed explicitly |
| Stringly-typed cache | `$script:Cache[$key]` hashtable | Typed `Cache` with serde JSON |
| No trait abstraction | Direct function calls | `Detector` trait, `Plugin` trait |
| Platform leakage | CIM cmdlets everywhere | `sysinfo` crate, `#[cfg(target_os)]` |
| No timeout enforcement | 3s timeout per command | `tokio::time::timeout` on scheduler |
| Wildcard imports | `. dot-source all *.ps1` | Explicit crate dependencies |
| Error swallowing | `$null` on failure | `Option<T>`, `Result<T, E>` |
| Inconsistent naming | `Get-JD*` vs `Get-JED*` | Consistent `snake_case` everywhere |

## Migration Plan

### Phase 1: Foundation (done)
- [x] Workspace structure
- [x] All crate scaffolding
- [x] Core types and traits
- [x] All 8 detectors ported
- [x] Themes, icons, layout
- [x] Config with merge
- [x] TTL cache
- [x] Plugin trait system
- [x] Doctor health checks
- [x] CLI with clap

### Phase 2: Parity
- [ ] Full ratatui TUI rendering (not just line output)
- [ ] Compact mode
- [ ] JSON and export output
- [ ] Benchmark mode
- [ ] All 16 CLI flags fully wired
- [ ] Config `set` subcommand
- [ ] Update check via GitHub releases API
- [ ] Windows-specific system info (edition, GPU, battery, power plan)
- [ ] Git section full parity (conflicted files, detached HEAD)
- [ ] GitHub top repos, current repo detection
- [ ] Vercel full deployment listing
- [ ] AI service spec-based detection

### Phase 3: Polish
- [ ] Installer (cargo install, winget, brew, scoop)
- [ ] Shell completions (zsh, fish, bash, pwsh)
- [ ] CI/CD pipeline (GitHub Actions)
- [ ] Integration tests
- [ ] Performance benchmarks
- [ ] WASM plugin runtime (wasmtime)
- [ ] man pages

## Dependency Justification

| Dependency | Reason |
|---|---|
| `tokio` | Async runtime for concurrent detection |
| `futures` | Stream combinators for detector batching |
| `clap` | Industry-standard CLI parser, derive API |
| `serde` / `serde_json` | Config serialization, cache persistence, JSON output |
| `toml` | TOML config file support |
| `thiserror` | Ergonomic error type derivation |
| `anyhow` | Flexible error handling in CLI |
| `tracing` / `tracing-subscriber` | Structured logging |
| `ratatui` / `crossterm` | Cross-platform TUI rendering |
| `directories` | Platform-appropriate config/cache paths |
| `which` | Cross-platform PATH lookup |
| `sysinfo` | Cross-platform system information |
| `whoami` | Username and hostname detection |
| `regex` | Version string extraction from tool output |
| `unicode-width` | CJK character width measurement |
| `async-trait` | Async trait methods (stable Rust compat) |

## Commands

```
jed                    # full dashboard
jed doctor             # health checks
jed config             # show config
jed config key val     # set config
jed cache clear        # clear cache
jed cache path         # show cache location
jed cache stats        # show cache stats
jed plugins            # list plugins
jed --theme nord       # use Nord theme
jed --mode compact     # compact output
jed --json             # JSON output
jed --plain            # plain text (no ANSI)
jed -r                 # force refresh (bypass cache)
jed --benchmark        # show timing info
jed --sections=git,system  # only specific sections
jed version            # show version
jed help               # show help
```
