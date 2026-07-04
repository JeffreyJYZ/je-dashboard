# Changelog

All notable changes to JEDashboard are documented in this file.
The format follows [Keep a Changelog](https://keepachangelog.com).

## [1.0.0] - 2026-06-06

### Added
- Initial public release.
- `inf` command with full dashboard rendering.
- Subcommands: `inf system`, `inf tools`, `inf frameworks`, `inf git`,
  `inf package`, `inf update`, `inf doctor`, `inf config`, `inf clear`,
  `inf version`, `inf help`.
- Seven built-in themes: Ocean (default), Arctic, Vercel, Catppuccin,
  TokyoNight, Nord, Dracula.
- System, identity, git, language, framework, database, cloud, editor,
  and project detectors.
- Width-aware layout with Full / Compact / Minimal modes.
- JSON, plain, and box output formats.
- Export mode (writes full detection data to
  `jedashboard-export.json`).
- Benchmark mode (`--benchmark`) prints per-section timings.
- TTL-based detection cache at `%LOCALAPPDATA%\JEDashboard\cache.json`.
- Plugin system: drop `.ps1` files into
  `%USERPROFILE%\.config\jedashboard\plugins\` to add custom sections.
- Pester test suite under `Tests/`.
