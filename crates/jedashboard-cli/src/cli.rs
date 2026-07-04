use clap::{Parser, Subcommand};
use std::path::PathBuf;

#[derive(Parser)]
#[command(
    name = "jd",
    version = env!("CARGO_PKG_VERSION"),
    about = "JEDashboard — cross-platform developer dashboard",
    long_about = "A modern, fast developer dashboard that displays system info, git status, language toolchains, frameworks, cloud tools, and more.",
)]
pub struct Cli {
    #[command(subcommand)]
    pub command: Option<Commands>,

    /// Theme to use (ocean, arctic, vercel, catppuccin, tokyonight, nord, dracula)
    #[arg(long = "theme", global = true)]
    pub theme: Option<String>,

    /// Output mode (full, compact, json, plain, boxed)
    #[arg(long = "mode", global = true)]
    pub mode: Option<String>,

    /// Override terminal width
    #[arg(long = "width", global = true)]
    pub width: Option<u16>,

    /// Disable color output
    #[arg(long = "no-color", global = true)]
    pub no_color: bool,

    /// Disable Nerd Font icons
    #[arg(long = "no-icons", global = true)]
    pub no_icons: bool,

    /// Output as JSON
    #[arg(long = "json", global = true)]
    pub json: bool,

    /// Output as plain text
    #[arg(long = "plain", global = true)]
    pub plain: bool,

    /// Benchmark mode (print timing info)
    #[arg(long = "benchmark", global = true)]
    pub benchmark: bool,

    /// Only show specified sections (comma-separated)
    #[arg(long = "sections", global = true)]
    pub sections: Option<String>,

    /// Force refresh all caches (bypass TTL)
    #[arg(short = 'r', long = "refresh", global = true)]
    pub refresh: bool,

    /// Enable verbose output
    #[arg(short, long, global = true)]
    pub verbose: bool,
}

#[derive(Subcommand)]
pub enum Commands {
    /// Run the full dashboard (default)
    Dashboard {
        /// Compact mode
        #[arg(long)]
        compact: bool,
    },

    /// Run environment health checks
    Doctor,

    /// Show or modify configuration
    Config {
        /// Configuration key to get/set
        key: Option<String>,
        /// Value to set
        value: Option<String>,
    },

    /// Cache management
    Cache {
        #[command(subcommand)]
        action: CacheCommand,
    },

    /// List installed plugins
    Plugins,

    /// Show dashboard version
    Version,

    /// Show help
    Help,
}

#[derive(Subcommand)]
pub enum CacheCommand {
    /// Clear the cache
    Clear,
    /// Show cache location
    Path,
    /// Show cache stats
    Stats,
}
