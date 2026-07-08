mod defaults;
mod merge;

pub use defaults::Defaults;
pub use merge::deep_merge;

use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::collections::HashMap;
use std::path::PathBuf;

/// Complete application configuration.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Config {
    #[serde(default = "default_theme")]
    pub theme: String,

    #[serde(default = "default_mode")]
    pub mode: String,

    #[serde(default)]
    pub width: Option<u16>,

    #[serde(default = "default_true")]
    pub color: bool,

    #[serde(default = "default_true")]
    pub icons: bool,

    #[serde(default)]
    pub nerd_font: bool,

    #[serde(default = "default_compact_threshold")]
    pub compact_threshold: u16,

    #[serde(default = "default_full_threshold")]
    pub full_threshold: u16,

    #[serde(default = "default_sections")]
    pub sections: HashMap<String, bool>,

    #[serde(default = "default_section_order")]
    pub section_order: Vec<String>,

    #[serde(default = "default_true")]
    pub update_check: bool,

    #[serde(default)]
    pub plugins: Vec<String>,

    #[serde(default = "default_cache_ttl_seconds")]
    pub cache_ttl_seconds: u64,

    #[serde(default)]
    pub export_path: Option<PathBuf>,
}

fn default_theme() -> String {
    "ocean".into()
}
fn default_mode() -> String {
    "full".into()
}
const fn default_true() -> bool {
    true
}
const fn default_compact_threshold() -> u16 {
    60
}
const fn default_full_threshold() -> u16 {
    100
}
fn default_sections() -> HashMap<String, bool> {
    Defaults::sections()
}
fn default_section_order() -> Vec<String> {
    Defaults::section_order()
}
const fn default_cache_ttl_seconds() -> u64 {
    300
}

impl Default for Config {
    fn default() -> Self {
        Defaults::config()
    }
}

impl Config {
    /// Load configuration from user config directory.
    /// Merges defaults with user overrides.
    pub fn load() -> Result<Self, ConfigError> {
        let base = Defaults::config();
        let mut base_value =
            serde_json::to_value(&base).map_err(|e| ConfigError::Validation(e.to_string()))?;
        if let Some(user) = Self::load_user()? {
            let overlay_value =
                serde_json::to_value(&user).map_err(|e| ConfigError::Validation(e.to_string()))?;
            deep_merge(&mut base_value, &overlay_value);
        }
        let result: Self = serde_json::from_value(base_value)
            .map_err(|e| ConfigError::Validation(e.to_string()))?;
        result.validate()?;
        Ok(result)
    }

    /// Load user config from standard locations.
    pub fn load_user() -> Result<Option<Self>, ConfigError> {
        if let Ok(path) = std::env::var("JEDASHBOARD_CONFIG") {
            return Self::load_from_path(path).map(Some);
        }
        for candidate in Self::candidate_paths() {
            if candidate.exists() {
                return Self::load_from_file(&candidate).map(Some);
            }
        }
        Ok(None)
    }

    /// Candidate config paths in priority order.
    pub fn candidate_paths() -> Vec<PathBuf> {
        let mut paths = Vec::new();
        if let Some(proj_dirs) = directories::ProjectDirs::from("com", "jedashboard", "JEDashboard")
        {
            paths.push(proj_dirs.config_dir().join("config.toml"));
            paths.push(proj_dirs.config_dir().join("config.json"));
        }
        if let Ok(home) = std::env::var("USERPROFILE").or_else(|_| std::env::var("HOME")) {
            let base = PathBuf::from(home);
            paths.push(base.join(".config").join("jedashboard").join("config.toml"));
            paths.push(base.join(".config").join("jedashboard").join("config.json"));
        }
        paths
    }

    fn load_from_path<P: AsRef<std::path::Path>>(path: P) -> Result<Self, ConfigError> {
        let path = path.as_ref();
        let contents =
            std::fs::read_to_string(path).map_err(|e| ConfigError::Read(path.to_path_buf(), e))?;
        Self::parse(&contents, path)
    }

    fn load_from_file(path: &std::path::Path) -> Result<Self, ConfigError> {
        Self::load_from_path(path)
    }

    fn parse(contents: &str, path: &std::path::Path) -> Result<Self, ConfigError> {
        let ext = path.extension().and_then(|e| e.to_str()).unwrap_or("json");
        match ext {
            "toml" => toml::from_str(contents)
                .map_err(|e| ConfigError::Parse(path.to_path_buf(), e.to_string())),
            "json" => serde_json::from_str(contents)
                .map_err(|e| ConfigError::Parse(path.to_path_buf(), e.to_string())),
            _ => Err(ConfigError::UnsupportedFormat(path.to_path_buf())),
        }
    }

    fn validate(&self) -> Result<(), ConfigError> {
        let valid_modes = ["full", "compact", "json", "plain", "boxed"];
        if !valid_modes.contains(&self.mode.as_str()) {
            return Err(ConfigError::Validation(format!(
                "invalid mode: {}",
                self.mode
            )));
        }
        Ok(())
    }
}

#[derive(Debug, thiserror::Error)]
pub enum ConfigError {
    #[error("failed to read config from {0}: {1}")]
    Read(PathBuf, std::io::Error),
    #[error("failed to parse config at {0}: {1}")]
    Parse(PathBuf, String),
    #[error("unsupported config format: {0}")]
    UnsupportedFormat(PathBuf),
    #[error("config validation failed: {0}")]
    Validation(String),
}
