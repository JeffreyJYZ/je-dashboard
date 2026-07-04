#[allow(clippy::wildcard_imports)]
use serde::{Deserialize, Serialize};
use std::collections::HashMap;

/// Semantic color identifier used across themes and rendering.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum ColorRole {
    Background,
    Foreground,
    Dimmed,
    Accent,
    Success,
    Warning,
    Error,
    Info,
    Border,
    BorderTitle,
    Title,
    Subtitle,
    Label,
    Value,
    SectionBg,
    SectionTitle,
    SectionBorder,
    Highlight,
    GitAhead,
    GitBehind,
    GitModified,
    GitStaged,
    GitUntracked,
    GitConflict,
    CpuLow,
    CpuMedium,
    CpuHigh,
    MemLow,
    MemMedium,
    MemHigh,
    DiskLow,
    DiskMedium,
    DiskHigh,
    BatteryLow,
    BatteryMedium,
    BatteryHigh,
    BatteryCharging,
    DeployReady,
    DeployBuilding,
    DeployError,
    DeployCanceled,
}

/// Theme definition: maps semantic color roles to hex strings.
pub type Theme = HashMap<ColorRole, String>;

/// Shell type detected on the current system.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Shell {
    Zsh,
    Fish,
    Pwsh,
    Cmd,
    Bash,
    Sh,
    Nushell,
    Elvish,
    Xonsh,
    Unknown,
}

/// Terminal emulator detected.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Terminal {
    WindowsTerminal,
    Alacritty,
    Wezterm,
    Kitty,
    ITerm2,
    Tmux,
    ConEmu,
    Screen,
    Unknown,
}

/// Operating system platform.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Platform {
    Windows,
    Linux,
    MacOS,
    Unknown,
}

/// Icon representation: Nerd Font codepoint with optional ASCII fallback.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Icon {
    pub name: String,
    pub codepoint: char,
    pub fallback: String,
}

/// A single dashboard section composed of pre-formatted lines.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Section {
    pub name: String,
    pub title: String,
    pub lines: Vec<String>,
    pub order: u32,
}

/// Aggregate dashboard context passed through the render pipeline.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DashboardContext {
    pub config_version: String,
    pub theme_name: String,
    pub width: u16,
    pub mode: OutputMode,
    pub platform: Platform,
    pub sections: Vec<Section>,
    pub timings: HashMap<String, f64>,
    pub warnings: Vec<String>,
}

/// Output rendering mode.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum OutputMode {
    Full,
    Compact,
    Json,
    Plain,
    Boxed,
}
