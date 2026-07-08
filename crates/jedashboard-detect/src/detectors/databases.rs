use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct DatabasesDetector;

impl Default for DatabasesDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for DatabasesDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("databases"),
            name: "Databases & Cloud".into(),
            networked: false,
            always_available: true,
            categories: vec![DetectorCategory::Database, DetectorCategory::Cloud],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let mut detections = Vec::new();

        // databases
        for (key, cmd, args, pattern) in DB_TOOLS {
            if let Some(v) = get_tool_version(cmd, args, pattern) {
                detections.push(Detection {
                    key: (*key).into(),
                    value: json!(&v),
                    display: format!("{cmd} {v}"),
                    icon: None,
                });
            }
        }

        // cloud
        for (key, cmd, args, pattern) in CLOUD_TOOLS {
            if command_exists(cmd) {
                let version =
                    get_tool_version(cmd, args, pattern).unwrap_or_else(|| "installed".into());
                detections.push(Detection {
                    key: (*key).into(),
                    value: json!(&version),
                    display: if version == "installed" {
                        format!("{cmd}")
                    } else {
                        format!("{cmd} {version}")
                    },
                    icon: None,
                });
            }
        }

        // editors
        for (key, cmd, args, pattern) in EDITOR_TOOLS {
            if command_exists(cmd) {
                let version =
                    get_tool_version(cmd, args, pattern).unwrap_or_else(|| "installed".into());
                detections.push(Detection {
                    key: (*key).into(),
                    value: json!(&version),
                    display: format!("{cmd} {version}"),
                    icon: None,
                });
            }
        }

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "tools".into(),
            section_title: "Tools & Cloud".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

const DB_TOOLS: &[(&str, &str, &[&str], &str)] = &[
    ("psql", "psql", &["--version"], r"psql.*?(\d+\.\d+)"),
    ("mysql", "mysql", &["--version"], r"Distrib\s+(\S+)"),
    ("mariadb", "mariadb", &["--version"], r"(\S+)"),
    ("sqlite3", "sqlite3", &["--version"], r"(\S+)"),
    ("mongod", "mongod", &["--version"], r"v(\S+)"),
    ("mongosh", "mongosh", &["--version"], r"(\S+)"),
    (
        "redis-cli",
        "redis-cli",
        &["--version"],
        r"redis-cli\s+(\S+)",
    ),
];

const CLOUD_TOOLS: &[(&str, &str, &[&str], &str)] = &[
    ("vercel", "vercel", &["--version"], r"Vercel CLI (\S+)"),
    ("netlify", "netlify", &["--version"], r"(\S+)"),
    ("wrangler", "wrangler", &["--version"], r"(\S+)"),
    ("aws", "aws", &["--version"], r"aws-cli/(\S+)"),
    ("az", "az", &["version"], r"azure-cli\s+(\S+)"),
    ("gcloud", "gcloud", &["version"], r"Google Cloud SDK (\S+)"),
    ("docker", "docker", &["--version"], r"Docker version (\S+)"),
    ("podman", "podman", &["--version"], r"podman version (\S+)"),
    (
        "kubectl",
        "kubectl",
        &["version", "--client"],
        r"ClientVersion.*?GitVersion.*?v(\S+)",
    ),
    ("helm", "helm", &["version", "--short"], r"v(\S+)"),
    (
        "terraform",
        "terraform",
        &["--version"],
        r"Terraform v(\S+)",
    ),
    ("pulumi", "pulumi", &["version"], r"v(\S+)"),
];

const EDITOR_TOOLS: &[(&str, &str, &[&str], &str)] = &[
    ("code", "code", &["--version"], r"(\S+)"),
    ("cursor", "cursor", &["--version"], r"(\S+)"),
    ("zed", "zed", &["--version"], r"(\S+)"),
    ("nvim", "nvim", &["--version"], r"NVIM v(\S+)"),
    ("vim", "vim", &["--version"], r"VIM - Vi IMproved (\S+)"),
    ("helix", "hx", &["--version"], r"(\S+)"),
];
