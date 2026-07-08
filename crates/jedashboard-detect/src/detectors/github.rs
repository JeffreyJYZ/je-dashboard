use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct GitHubDetector;

impl Default for GitHubDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for GitHubDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("github"),
            name: "GitHub".into(),
            networked: true,
            always_available: false,
            categories: vec![DetectorCategory::Service],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let mut detections = Vec::new();

        if !command_exists("gh") {
            return DetectionResult {
                detector_id: self.meta().id,
                section_name: "github".into(),
                section_title: "GitHub".into(),
                detections,
                error: None,
                duration_ms: 0.0,
            };
        }

        detections.push(detect_user());
        detections.push(detect_repo_counts());

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "github".into(),
            section_title: "GitHub".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn detect_user() -> Detection {
    let user = run_command(&["gh", "api", "user", "--jq", ".login"]).unwrap_or_default();
    Detection {
        key: "user".into(),
        value: json!(&user),
        display: if user.is_empty() {
            "not logged in".into()
        } else {
            user
        },
        icon: None,
    }
}

fn detect_repo_counts() -> Detection {
    let public = run_command(&["gh", "api", "user", "--jq", ".public_repos"])
        .ok()
        .and_then(|s| s.parse::<u32>().ok())
        .unwrap_or(0);

    let private = run_command(&["gh", "api", "user", "--jq", ".total_private_repos"])
        .ok()
        .and_then(|s| s.parse::<u32>().ok())
        .unwrap_or(0);

    Detection {
        key: "repo_counts".into(),
        value: json!({"public": public, "private": private}),
        display: format!("{public} public, {private} private repos"),
        icon: None,
    }
}
