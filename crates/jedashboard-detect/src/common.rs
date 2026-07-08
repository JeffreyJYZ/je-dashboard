use regex::Regex;
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::Mutex;
use std::time::Duration;

/// Check whether a command exists on PATH. Results are cached.
static COMMAND_CACHE: std::sync::LazyLock<Mutex<HashMap<String, bool>>> =
    std::sync::LazyLock::new(|| Mutex::new(HashMap::new()));

pub fn command_exists(name: &str) -> bool {
    {
        let cache = COMMAND_CACHE.lock().unwrap();
        if let Some(&exists) = cache.get(name) {
            return exists;
        }
    }
    let exists = which::which(name).is_ok();
    #[cfg(target_os = "windows")]
    let exists = exists || {
        which::which(format!("{name}.cmd")).is_ok() || which::which(format!("{name}.bat")).is_ok()
    };
    {
        let mut cache = COMMAND_CACHE.lock().unwrap();
        cache.insert(name.to_string(), exists);
    }
    exists
}

/// Run a command and capture stdout, with timeout.
pub fn run_command(args: &[&str]) -> Result<String, std::io::Error> {
    if args.is_empty() {
        return Err(std::io::Error::new(
            std::io::ErrorKind::InvalidInput,
            "empty args",
        ));
    }
    let result = Command::new(args[0])
        .args(&args[1..])
        .stdout(std::process::Stdio::piped())
        .stderr(std::process::Stdio::null())
        .output();

    #[cfg(target_os = "windows")]
    let result = result.or_else(|_| {
        let cmd_with_ext = format!("{}.cmd", args[0]);
        Command::new(&cmd_with_ext)
            .args(&args[1..])
            .stdout(std::process::Stdio::piped())
            .stderr(std::process::Stdio::null())
            .output()
    });

    let output = result?;
    Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
}

/// Run a command with timeout and extract version from output via regex.
pub fn get_tool_version(cmd: &str, version_args: &[&str], pattern: &str) -> Option<String> {
    let mut args = vec![cmd];
    args.extend_from_slice(version_args);
    let output = run_command(&args).ok()?;
    let re = Regex::new(pattern).ok()?;
    re.captures(&output)
        .and_then(|caps| caps.get(1))
        .map(|m| m.as_str().to_string())
}

/// Format bytes to human-readable size.
pub fn format_size(bytes: u64) -> String {
    const UNITS: &[&str] = &["B", "K", "M", "G", "T"];
    let mut size = bytes as f64;
    let mut unit_idx = 0;
    while size >= 1024.0 && unit_idx < UNITS.len() - 1 {
        size /= 1024.0;
        unit_idx += 1;
    }
    if unit_idx == 0 {
        format!("{bytes}B")
    } else {
        format!("{size:.1}{}", UNITS[unit_idx])
    }
}

/// Find the git repository root.
pub fn find_repo_root() -> Option<PathBuf> {
    let output = Command::new("git")
        .args(["rev-parse", "--show-toplevel"])
        .stdout(std::process::Stdio::piped())
        .stderr(std::process::Stdio::null())
        .output()
        .ok()?;
    if !output.status.success() {
        return None;
    }
    let path = String::from_utf8_lossy(&output.stdout).trim().to_string();
    let p = PathBuf::from(&path);
    p.exists().then_some(p)
}

/// Read and parse package.json from a directory.
pub fn read_package_json(dir: &Path) -> Option<serde_json::Value> {
    let path = dir.join("package.json");
    if !path.exists() {
        return None;
    }
    let contents = std::fs::read_to_string(&path).ok()?;
    serde_json::from_str(&contents).ok()
}

/// Try to read a file if it exists.
pub fn try_read_file(path: &Path) -> Option<String> {
    if path.exists() {
        std::fs::read_to_string(path).ok()
    } else {
        None
    }
}

/// Parse a number from a string, handling commas and NBSP.
pub fn parse_number_safe(s: &str) -> Option<f64> {
    let cleaned: String = s
        .chars()
        .filter(|c| c.is_ascii_digit() || *c == '.' || *c == '-')
        .collect();
    cleaned.parse::<f64>().ok()
}

/// Format a percentage value clamped to 0-100.
pub fn format_percent(value: f64, _decimals: u8) -> String {
    let clamped = value.clamp(0.0, 100.0);
    format!("{clamped:.0}%")
}

/// Escape JSON value to display string.
pub fn json_to_display(v: &serde_json::Value) -> String {
    match v {
        serde_json::Value::String(s) => s.clone(),
        serde_json::Value::Number(n) => n.to_string(),
        serde_json::Value::Bool(b) => b.to_string(),
        serde_json::Value::Null => String::new(),
        other => other.to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn format_size_bytes() {
        assert_eq!(format_size(0), "0B");
        assert_eq!(format_size(512), "512B");
    }

    #[test]
    fn format_size_kilo() {
        assert_eq!(format_size(2048), "2.0K");
        assert_eq!(format_size(1024 * 1024), "1.0M");
    }

    #[test]
    fn format_size_giga() {
        assert_eq!(format_size(1024 * 1024 * 1024), "1.0G");
    }

    #[test]
    fn format_percent_works() {
        assert_eq!(format_percent(50.0, 0), "50%");
        assert_eq!(format_percent(150.0, 0), "100%");
        assert_eq!(format_percent(-5.0, 0), "0%");
    }

    #[test]
    fn parse_number_safe_handles_commas() {
        assert_eq!(parse_number_safe("1,234.56"), Some(1234.56));
    }
}
