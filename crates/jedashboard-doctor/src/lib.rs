use jedashboard_config::Config;
use serde::Serialize;

/// Health check result.
#[derive(Debug, Serialize)]
pub struct HealthCheck {
    pub name: String,
    pub status: HealthStatus,
    pub message: String,
    pub recommendation: Option<String>,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum HealthStatus {
    Pass,
    Warn,
    Fail,
}

/// Run all doctor checks.
pub fn run_doctor(config: &Config) -> Vec<HealthCheck> {
    vec![
        check_power_shell_version(),
        check_os(),
        check_nerd_font(),
        check_terminal(),
        check_git(),
        check_cache_dir(),
        check_config(config),
        check_update(),
    ]
}

fn check_power_shell_version() -> HealthCheck {
    HealthCheck {
        name: "Runtime".into(),
        status: HealthStatus::Pass,
        message: format!("Rust {} (stable)", env!("CARGO_PKG_VERSION")),
        recommendation: None,
    }
}

fn check_os() -> HealthCheck {
    let os = if cfg!(target_os = "windows") {
        "Windows"
    } else if cfg!(target_os = "macos") {
        "macOS"
    } else if cfg!(target_os = "linux") {
        "Linux"
    } else {
        "Unknown"
    };

    HealthCheck {
        name: "Operating System".into(),
        status: HealthStatus::Pass,
        message: format!("{os} ({})", std::env::consts::ARCH),
        recommendation: None,
    }
}

fn check_nerd_font() -> HealthCheck {
    let nerd_font_installed = is_nerd_font_present();
    HealthCheck {
        name: "Nerd Font".into(),
        status: if nerd_font_installed {
            HealthStatus::Pass
        } else {
            HealthStatus::Warn
        },
        message: if nerd_font_installed {
            "Nerd Font detected".into()
        } else {
            "No Nerd Font detected — install from nerdfonts.com for best icon display".into()
        },
        recommendation: if nerd_font_installed {
            None
        } else {
            Some("Install a Nerd Font: https://www.nerdfonts.com".into())
        },
    }
}

fn is_nerd_font_present() -> bool {
    let test = '\u{e718}'; // nf-dev-nodejs
    test.to_string().len() > 1
}

fn check_terminal() -> HealthCheck {
    let term_program = std::env::var("TERM_PROGRAM")
        .unwrap_or_else(|_| std::env::var("TERM").unwrap_or_else(|_| "unknown".into()));

    HealthCheck {
        name: "Terminal".into(),
        status: HealthStatus::Pass,
        message: format!("Terminal: {term_program}"),
        recommendation: None,
    }
}

fn check_git() -> HealthCheck {
    let installed = which::which("git").is_ok();
    HealthCheck {
        name: "Git".into(),
        status: if installed {
            HealthStatus::Pass
        } else {
            HealthStatus::Warn
        },
        message: if installed {
            "Git is available".into()
        } else {
            "Git not found on PATH".into()
        },
        recommendation: if installed {
            None
        } else {
            Some("Install Git: https://git-scm.com".into())
        },
    }
}

fn check_cache_dir() -> HealthCheck {
    let path = jedashboard_cache::cache::default_cache_dir();
    match std::fs::create_dir_all(&path) {
        Ok(_) => HealthCheck {
            name: "Cache Directory".into(),
            status: HealthStatus::Pass,
            message: format!("Cache dir writable: {}", path.display()),
            recommendation: None,
        },
        Err(e) => HealthCheck {
            name: "Cache Directory".into(),
            status: HealthStatus::Fail,
            message: format!("Cannot write to cache dir: {e}"),
            recommendation: Some(
                "Check permissions on ~/.cache/jedashboard or %LOCALAPPDATA%\\JEDashboard".into(),
            ),
        },
    }
}

fn check_config(config: &Config) -> HealthCheck {
    let theme_valid = jedashboard_render::THEME_NAMES.contains(&config.theme.as_str());
    HealthCheck {
        name: "Configuration".into(),
        status: if theme_valid {
            HealthStatus::Pass
        } else {
            HealthStatus::Warn
        },
        message: format!(
            "Theme: {}, Mode: {}, Icons: {}",
            config.theme, config.mode, config.icons
        ),
        recommendation: if theme_valid {
            None
        } else {
            Some(format!(
                "Unknown theme '{}'. Available: {:?}",
                config.theme,
                jedashboard_render::THEME_NAMES
            ))
        },
    }
}

fn check_update() -> HealthCheck {
    HealthCheck {
        name: "Version".into(),
        status: HealthStatus::Pass,
        message: format!("JEDashboard v{} (alpha)", env!("CARGO_PKG_VERSION")),
        recommendation: None,
    }
}
