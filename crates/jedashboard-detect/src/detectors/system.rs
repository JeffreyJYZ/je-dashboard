use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct SystemDetector;

impl Default for SystemDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for SystemDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("system"),
            name: "System".into(),
            networked: false,
            always_available: true,
            categories: vec![DetectorCategory::System],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let mut detections = Vec::new();
        let mut sys = sysinfo::System::new_all();
        sys.refresh_all();

        detections.push(detect_os());
        detections.push(detect_kernel());
        detections.push(detect_username());
        detections.push(detect_hostname());
        detections.push(detect_uptime());
        detections.push(detect_cpu(&sys));
        detections.push(detect_memory(&sys));
        detections.push(detect_disks());
        detections.push(detect_shell());
        detections.push(detect_terminal());
        detections.push(detect_arch());

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "system".into(),
            section_title: "System".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn mk(key: &str, display: String, icon: &str) -> Detection {
    Detection {
        key: key.into(),
        value: json!(&display),
        display,
        icon: Some(icon.into()),
    }
}

fn detect_os() -> Detection {
    mk(
        "os",
        format!("{} {}", std::env::consts::OS, std::env::consts::ARCH),
        "windows",
    )
}

fn detect_kernel() -> Detection {
    mk(
        "kernel",
        sysinfo::System::kernel_version().unwrap_or_else(|| "unknown".into()),
        "gear",
    )
}

fn detect_username() -> Detection {
    mk("username", whoami::username(), "user")
}

fn detect_hostname() -> Detection {
    mk("hostname", whoami::devicename(), "host")
}

fn detect_uptime() -> Detection {
    mk("uptime", format_uptime(sysinfo::System::uptime()), "uptime")
}

fn detect_cpu(sys: &sysinfo::System) -> Detection {
    let cpu = sys.cpus().first();
    let brand = cpu
        .map(|c| c.brand().to_string())
        .unwrap_or_else(|| "Unknown".into());
    let count = sys.cpus().len();
    mk("cpu", format!("{brand} ({count} cores)"), "cpu")
}

fn detect_memory(sys: &sysinfo::System) -> Detection {
    let total = sys.total_memory();
    let used = sys.used_memory();
    let pct = if total > 0 {
        (used as f64 / total as f64) * 100.0
    } else {
        0.0
    };
    mk(
        "memory",
        format!(
            "{} / {} ({:.0}%)",
            format_size(used),
            format_size(total),
            pct
        ),
        "memory",
    )
}

fn detect_disks() -> Detection {
    let mut disk_info = Vec::new();
    let sys = sysinfo::Disks::new_with_refreshed_list();
    for disk in sys.list() {
        disk_info.push(format!(
            "{} {} {} free",
            disk.mount_point().to_string_lossy(),
            format_size(disk.total_space()),
            format_size(disk.available_space())
        ));
    }
    mk("disks", disk_info.join(" | "), "disk")
}

fn detect_shell() -> Detection {
    mk("shell", detect_shell_inner(), "shell")
}

fn detect_shell_inner() -> String {
    if let Ok(parent) = std::env::var("SHELL") {
        return parent;
    }
    #[cfg(target_os = "windows")]
    {
        if let Ok(parent) = std::env::var("COMSPEC") {
            return parent;
        }
    }
    "unknown".into()
}

fn detect_terminal() -> Detection {
    mk("terminal", detect_terminal_inner(), "terminal")
}

fn detect_terminal_inner() -> String {
    if let Ok(term) = std::env::var("TERM_PROGRAM") {
        return term;
    }
    if std::env::var("WT_SESSION").is_ok() {
        return "Windows Terminal".into();
    }
    if let Ok(term) = std::env::var("TERM") {
        return term;
    }
    "unknown".into()
}

fn detect_arch() -> Detection {
    mk("arch", std::env::consts::ARCH.to_string(), "info")
}

fn format_uptime(seconds: u64) -> String {
    let days = seconds / 86400;
    let hours = (seconds % 86400) / 3600;
    let mins = (seconds % 3600) / 60;
    if days > 0 {
        format!("{days}d {hours}h {mins}m")
    } else if hours > 0 {
        format!("{hours}h {mins}m")
    } else {
        format!("{mins}m")
    }
}
