use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct VercelDetector;

impl Default for VercelDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for VercelDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("vercel"),
            name: "Vercel".into(),
            networked: true,
            always_available: false,
            categories: vec![DetectorCategory::Service],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let mut detections = Vec::new();

        if !command_exists("vercel") {
            return DetectionResult {
                detector_id: self.meta().id,
                section_name: "vercel".into(),
                section_title: "Vercel".into(),
                detections,
                error: None,
                duration_ms: 0.0,
            };
        }

        detections.push(detect_vercel_account());
        detections.push(detect_vercel_project());

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "vercel".into(),
            section_title: "Vercel".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn detect_vercel_account() -> Detection {
    let account = run_command(&["vercel", "whoami"]).unwrap_or_default();
    Detection {
        key: "vercel_account".into(),
        value: json!(&account),
        display: if account.is_empty() {
            "not logged in".into()
        } else {
            account
        },
        icon: None,
    }
}

fn detect_vercel_project() -> Detection {
    let cwd = std::env::current_dir().unwrap_or_default();
    let project_json = cwd.join(".vercel").join("project.json");

    let project = if project_json.exists() {
        try_read_file(&project_json)
            .and_then(|c| serde_json::from_str::<serde_json::Value>(&c).ok())
            .and_then(|v| v.get("name").and_then(|n| n.as_str()).map(String::from))
            .unwrap_or_else(|| "unknown".into())
    } else {
        "no local project".into()
    };

    Detection {
        key: "vercel_project".into(),
        value: json!(&project),
        display: project,
        icon: None,
    }
}
