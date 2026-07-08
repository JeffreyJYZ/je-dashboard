use crate::cli;
use clap::Parser;
use jedashboard_cache::cache::Cache;
use jedashboard_config::Config;
use jedashboard_core::DashboardEngine;
use jedashboard_doctor;
use jedashboard_render;
use tracing_subscriber::EnvFilter;

pub async fn run() -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("warn")),
        )
        .init();

    let cli = cli::Cli::parse();
    let base_config = Config::load().unwrap_or_else(|_| Config::default());
    let config = apply_overrides(base_config, &cli);

    match cli
        .command
        .as_ref()
        .unwrap_or(&cli::Commands::Dashboard { compact: false })
    {
        cli::Commands::Dashboard { compact } => {
            let mode = config.mode.clone();
            let mut engine =
                DashboardEngine::new(config.clone()).map_err(|e| anyhow::anyhow!("{e}"))?;
            let output = engine.run(cli.refresh).await;

            if cli.json {
                println!("{}", engine.as_json(&output));
            } else if cli.plain {
                println!("{}", engine.as_plain(&output.sections));
            } else {
                if cli.benchmark {
                    eprintln!("Timings: {:?}", output.timings);
                }
                if let Some(styled) = &output.styled_output {
                    print!("{styled}");
                }
            }
        }

        cli::Commands::Doctor => {
            let checks = jedashboard_doctor::run_doctor(&config);
            for check in &checks {
                let status = match check.status {
                    jedashboard_doctor::HealthStatus::Pass => "PASS",
                    jedashboard_doctor::HealthStatus::Warn => "WARN",
                    jedashboard_doctor::HealthStatus::Fail => "FAIL",
                };
                println!("[{status}] {}: {}", check.name, check.message);
                if let Some(rec) = &check.recommendation {
                    println!("       -> {rec}");
                }
            }
        }

        cli::Commands::Config { key, value } => {
            if let Some(k) = key {
                if let Some(v) = value {
                    println!("Would set config {k} = {v}");
                } else {
                    println!("Config key: {k}");
                }
            } else {
                let json = serde_json::to_string_pretty(&config).unwrap_or_default();
                println!("{json}");
            }
        }

        cli::Commands::Cache { action } => {
            let cache_path = jedashboard_cache::cache::default_cache_dir().join("cache.json");
            match action {
                cli::CacheCommand::Clear => {
                    Cache::new(cache_path, 300)?.clear()?;
                    println!("Cache cleared.");
                }
                cli::CacheCommand::Path => {
                    println!("Cache path: {}", cache_path.display());
                }
                cli::CacheCommand::Stats => {
                    let cache = Cache::new(cache_path, 300)?;
                    println!("Cache entries: {}", cache.len());
                }
            }
        }

        cli::Commands::Plugins => {
            println!("Plugins: (none registered)");
        }

        cli::Commands::Version => {
            println!("JEDashboard v{}", env!("CARGO_PKG_VERSION"));
            println!("  Rust: {}", rustc_version());
            println!(
                "  Platform: {} {}",
                std::env::consts::OS,
                std::env::consts::ARCH
            );
        }

        cli::Commands::Help => {
            cli::Cli::parse_from(["jed", "--help"]);
        }
    }

    Ok(())
}

fn apply_overrides(mut config: Config, cli: &cli::Cli) -> Config {
    if let Some(ref theme) = cli.theme {
        config.theme = theme.clone();
    }
    if let Some(ref mode) = cli.mode {
        config.mode = mode.clone();
    }
    if let Some(width) = cli.width {
        config.width = Some(width);
    }
    if cli.no_color {
        config.color = false;
    }
    if cli.no_icons {
        config.nerd_font = false;
    }
    if let Some(ref sections) = cli.sections {
        for s in config.sections.values_mut() {
            *s = false;
        }
        for s in sections.split(',') {
            config.sections.insert(s.trim().to_string(), true);
        }
    }
    if cli.json {
        config.mode = "json".into();
    }
    if cli.plain {
        config.mode = "plain".into();
    }
    config
}

fn rustc_version() -> String {
    std::process::Command::new("rustc")
        .arg("--version")
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .map(|s| s.trim().to_string())
        .unwrap_or_else(|| "unknown".into())
}
