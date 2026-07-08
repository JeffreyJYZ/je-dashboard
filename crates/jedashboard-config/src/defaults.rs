use crate::Config;
use std::collections::HashMap;

pub struct Defaults;

impl Defaults {
    pub fn config() -> Config {
        Config {
            theme: "ocean".into(),
            mode: "full".into(),
            width: None,
            color: true,
            icons: true,
            nerd_font: true,
            compact_threshold: 60,
            full_threshold: 100,
            sections: Self::sections(),
            section_order: Self::section_order(),
            update_check: true,
            plugins: Vec::new(),
            cache_ttl_seconds: 300,
            export_path: None,
        }
    }

    pub fn sections() -> HashMap<String, bool> {
        [
            ("identity", true),
            ("system", true),
            ("git", true),
            ("languages", true),
            ("frameworks", true),
            ("frontend", true),
            ("project", true),
            ("databases", true),
            ("cloud", true),
            ("editors", true),
            ("github", true),
            ("ai", true),
            ("vercel", true),
        ]
        .into_iter()
        .map(|(k, v)| (k.to_string(), v))
        .collect()
    }

    pub fn section_order() -> Vec<String> {
        vec![
            "identity",
            "system",
            "git",
            "languages",
            "frameworks",
            "frontend",
            "project",
            "databases",
            "cloud",
            "editors",
            "github",
            "ai",
            "vercel",
        ]
        .into_iter()
        .map(String::from)
        .collect()
    }
}
