use jedashboard_cache::cache::Cache;
use jedashboard_config::Config;
use jedashboard_detect::{
    detectors::create_default_scheduler, DetectionResult, Scheduler, SchedulerConfig,
};
use jedashboard_plugin::PluginRegistry;
use jedashboard_render::{ansi::colorize, icon_glyph, load_theme, visible_length};
use serde::Serialize;
use std::collections::HashMap;
use std::time::Instant;

/// The core dashboard engine. Orchestrates detection, rendering, and output.
pub struct DashboardEngine {
    pub config: Config,
    cache: Cache,
    plugins: PluginRegistry,
}

/// Aggregate dashboard output.
#[derive(Debug, Serialize)]
pub struct DashboardOutput {
    pub sections: Vec<SectionOutput>,
    pub timings: HashMap<String, f64>,
    pub warnings: Vec<String>,
    #[serde(skip)]
    pub styled_output: Option<String>,
}

/// Output for a single section.
#[derive(Debug, Serialize)]
pub struct SectionOutput {
    pub name: String,
    pub title: String,
    pub lines: Vec<String>,
}

impl DashboardEngine {
    pub fn new(config: Config) -> Result<Self, Box<dyn std::error::Error + Send + Sync>> {
        let cache_path = jedashboard_cache::cache::default_cache_dir().join("cache.json");
        let cache = Cache::new(cache_path, config.cache_ttl_seconds)?;
        Ok(Self {
            config,
            cache,
            plugins: PluginRegistry::new(),
        })
    }

    /// Register a plugin.
    pub fn register_plugin(&mut self, plugin: Box<dyn jedashboard_plugin::Plugin>) {
        self.plugins.register(plugin);
    }

    /// Run the full dashboard: detect, format, render.
    /// If `force_refresh` is true, clear cache before detection.
    pub async fn run(&mut self, force_refresh: bool) -> DashboardOutput {
        let overall = Instant::now();
        let mut timings = HashMap::new();

        if force_refresh {
            let _ = self.cache.clear();
        }

        let detect_start = Instant::now();
        let scheduler_cfg = SchedulerConfig::default();
        let scheduler = create_default_scheduler(scheduler_cfg);
        let detection_results = scheduler.run_all().await;
        timings.insert(
            "detection_ms".into(),
            detect_start.elapsed().as_secs_f64() * 1000.0,
        );

        let format_start = Instant::now();
        let theme = load_theme(&self.config.theme);
        let styled_output = self.render_boxed(&detection_results, 100);
        timings.insert(
            "format_ms".into(),
            format_start.elapsed().as_secs_f64() * 1000.0,
        );

        // Build structured sections for JSON/plain output
        let mut sections = self.format_results(&detection_results);

        let plugin_results = self.plugins.execute_all();
        for pr in plugin_results {
            if pr.error.is_none() {
                let lines: Vec<String> = pr
                    .detections
                    .iter()
                    .map(|d| format!("  {}: {}", d.key, d.display))
                    .collect();
                if !lines.is_empty() {
                    sections.push(SectionOutput {
                        name: pr.section_name,
                        title: pr.section_title,
                        lines,
                    });
                }
            }
        }

        timings.insert("total_ms".into(), overall.elapsed().as_secs_f64() * 1000.0);

        DashboardOutput {
            sections,
            timings,
            warnings: Vec::new(),
            styled_output: Some(styled_output),
        }
    }

    fn format_results(&self, results: &[DetectionResult]) -> Vec<SectionOutput> {
        let theme = load_theme(&self.config.theme);
        let mut sections = Vec::new();
        let enabled: std::collections::HashSet<&str> = self
            .config
            .sections
            .iter()
            .filter(|(_, &v)| v)
            .map(|(k, _)| k.as_str())
            .collect();

        for result in results {
            if result.detections.is_empty() {
                continue;
            }
            if !enabled.contains(result.section_name.as_str()) {
                continue;
            }

            let mut lines = Vec::new();
            for d in &result.detections {
                if d.display.is_empty() {
                    continue;
                }
                let icon = d.icon.as_deref().unwrap_or(&result.section_name);
                let line = format!("{icon} {}: {}", d.key, d.display);
                lines.push(line);
            }

            sections.push(SectionOutput {
                name: result.section_name.clone(),
                title: result.section_title.clone(),
                lines,
            });
        }

        sections
    }

    /// Render styled output with Unicode box framing and ANSI colors.
    pub fn render_boxed(&self, results: &[DetectionResult], width: u16) -> String {
        let inner = width.saturating_sub(4).max(40) as usize;
        let mut out = String::new();
        let accent = "#58A6FF";
        let border = "#30363D";
        let dimmed = "#484F58";

        // top title bar
        let title = " JEDashboard v2 ";
        let h = '─';
        let remaining_h = inner.saturating_sub(title.len());
        let ansi_reset = "\x1b[0m";
        out.push_str(&format!("{ansi_reset}"));
        out.push_str(&colorize("╭", border));
        out.push_str(&colorize(title, accent));
        out.push_str(&colorize(&h.to_string().repeat(remaining_h), border));
        out.push_str(&colorize("╮\n", border));

        let enabled: std::collections::HashSet<&str> = self
            .config
            .sections
            .iter()
            .filter(|(_, &v)| v)
            .map(|(k, _)| k.as_str())
            .collect();

        for result in results {
            if result.detections.is_empty() || !enabled.contains(result.section_name.as_str()) {
                continue;
            }

            // section header
            let icon_name = result
                .detections
                .first()
                .and_then(|d| d.icon.as_deref())
                .unwrap_or(&result.section_name);
            let icon = icon_glyph(icon_name, self.config.nerd_font);
            let header = format!(" {icon} {} ", result.section_title);
            let vis = visible_length(&header);
            let remaining = inner.saturating_sub(vis + 2);
            out.push_str(&colorize("│", border));
            out.push(' ');
            out.push_str(&colorize(&header, accent));
            out.push_str(&colorize(&format!("{0:─>1$}", "", remaining), dimmed));
            out.push_str(&format!(" {ansi_reset}"));
            out.push_str(&colorize("│\n", border));

            // section lines
            for d in &result.detections {
                if d.display.is_empty() {
                    continue;
                }
                let icon = icon_glyph(
                    d.icon.as_deref().unwrap_or(&result.section_name),
                    self.config.nerd_font,
                );
                let line = format!("  {icon} {}: {}", d.key, d.display);
                let vis = visible_length(&line);
                let padding = (inner + 2).saturating_sub(vis + 1);
                out.push_str(&colorize("│", border));
                out.push(' ');
                out.push_str(&format!("{line}{0: <1$}", "", padding));
                out.push_str(&colorize("│\n", border));
            }

            // separator
            out.push_str(&colorize("│", border));
            out.push_str(&colorize(&h.to_string().repeat(inner), dimmed));
            out.push_str(&colorize("│\n", border));
        }

        // bottom
        out.push_str(&colorize("╰", border));
        out.push_str(&colorize(&h.to_string().repeat(inner), border));
        out.push_str(&colorize("╯\n", border));
        out.push_str(ansi_reset);

        out
    }

    /// Output sections as JSON.
    pub fn as_json(&self, output: &DashboardOutput) -> String {
        serde_json::to_string_pretty(output).unwrap_or_else(|_| "{}".into())
    }

    /// Output sections as plain text (no ANSI).
    pub fn as_plain(&self, sections: &[SectionOutput]) -> String {
        let mut out = String::new();
        for section in sections {
            out.push_str(&format!("── {} ──\n", section.title));
            for line in &section.lines {
                out.push_str(line);
                out.push('\n');
            }
            out.push('\n');
        }
        out
    }
}
