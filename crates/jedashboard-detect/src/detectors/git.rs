use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct GitDetector;

impl Default for GitDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for GitDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("git"),
            name: "Git".into(),
            networked: false,
            always_available: false,
            categories: vec![DetectorCategory::Vcs],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let repo_root = find_repo_root();
        let mut detections = Vec::new();

        if repo_root.is_none() {
            return DetectionResult {
                detector_id: self.meta().id,
                section_name: "git".into(),
                section_title: "Git".into(),
                detections,
                error: None,
                duration_ms: 0.0,
            };
        }

        detections.push(detect_branch());
        detections.push(detect_ahead_behind());
        detections.push(detect_status());
        detections.push(detect_stash());
        detections.push(detect_last_commit());
        detections.push(detect_remote());
        detections.push(detect_repo_size(&repo_root.unwrap()));

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "git".into(),
            section_title: "Git".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn detect_branch() -> Detection {
    let branch = run_command(&["git", "rev-parse", "--abbrev-ref", "HEAD"])
        .unwrap_or_else(|_| "unknown".into());
    Detection {
        key: "branch".into(),
        value: json!(&branch),
        display: branch,
        icon: None,
    }
}

fn detect_ahead_behind() -> Detection {
    let ahead = run_command(&["git", "rev-list", "--count", "@{u}..HEAD"])
        .ok()
        .and_then(|s| s.parse::<u32>().ok())
        .unwrap_or(0);
    let behind = run_command(&["git", "rev-list", "--count", "HEAD..@{u}"])
        .ok()
        .and_then(|s| s.parse::<u32>().ok())
        .unwrap_or(0);
    Detection {
        key: "ahead_behind".into(),
        value: json!({"ahead": ahead, "behind": behind}),
        display: format!("+{ahead}/-{behind}"),
        icon: None,
    }
}

fn detect_status() -> Detection {
    let output = run_command(&["git", "status", "--porcelain", "--branch"]).unwrap_or_default();
    let staged: Vec<_> = output.lines().filter(|l| l.starts_with("##")).collect();
    let modified = output
        .lines()
        .filter(|l| !l.starts_with("##") && !l.starts_with("??"))
        .count();
    let untracked = output.lines().filter(|l| l.starts_with("??")).count();

    Detection {
        key: "status".into(),
        value: json!({"staged": staged.len(), "modified": modified, "untracked": untracked}),
        display: format!(
            "{} staged, {} modified, {} untracked",
            staged.len(),
            modified,
            untracked
        ),
        icon: None,
    }
}

fn detect_stash() -> Detection {
    let count = run_command(&["git", "stash", "list"])
        .map(|s| s.lines().count())
        .unwrap_or(0);
    Detection {
        key: "stash".into(),
        value: json!(count),
        display: format!("{count} stashes"),
        icon: None,
    }
}

fn detect_last_commit() -> Detection {
    let hash = run_command(&["git", "log", "-1", "--format=%h"]).unwrap_or_default();
    let subject = run_command(&["git", "log", "-1", "--format=%s"]).unwrap_or_default();
    let author = run_command(&["git", "log", "-1", "--format=%an"]).unwrap_or_default();
    Detection {
        key: "last_commit".into(),
        value: json!({"hash": hash, "subject": subject, "author": author}),
        display: format!("{hash} {subject} ({author})"),
        icon: None,
    }
}

fn detect_remote() -> Detection {
    let remote = run_command(&["git", "remote", "get-url", "origin"]).unwrap_or_default();
    Detection {
        key: "remote".into(),
        value: json!(&remote),
        display: remote.chars().take(80).collect(),
        icon: None,
    }
}

fn detect_repo_size(_root: &std::path::Path) -> Detection {
    let output = run_command(&["git", "count-objects", "-vH"]).unwrap_or_default();
    let size_str = output
        .lines()
        .find(|l| l.starts_with("size-pack"))
        .map(|l| l.split_whitespace().nth(1).unwrap_or("?").to_string())
        .unwrap_or_else(|| "?".into());
    Detection {
        key: "repo_size".into(),
        value: json!(&size_str),
        display: size_str,
        icon: None,
    }
}
