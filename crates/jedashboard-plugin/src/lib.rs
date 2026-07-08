use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::path::PathBuf;

/// A detected value rendered in a plugin section.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PluginDetection {
    pub key: String,
    pub display: String,
}

/// The result of a plugin's execution.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PluginResult {
    pub section_name: String,
    pub section_title: String,
    pub detections: Vec<PluginDetection>,
    pub after_section: Option<String>,
    pub error: Option<String>,
}

/// Trait that all plugins must implement.
pub trait Plugin: Send + Sync {
    /// Unique plugin identifier.
    fn id(&self) -> &str;

    /// Human-readable name.
    fn name(&self) -> &str;

    /// Plugin semantic version.
    fn version(&self) -> &str;

    /// Execute the plugin and return rendered results.
    fn execute(&self, context: &PluginContext) -> PluginResult;
}

/// Context provided to plugins during execution.
#[derive(Debug, Clone)]
pub struct PluginContext {
    pub working_directory: PathBuf,
    pub home_directory: PathBuf,
    pub config_directory: PathBuf,
    pub data: HashMap<String, serde_json::Value>,
}

impl Default for PluginContext {
    fn default() -> Self {
        Self::new()
    }
}

impl PluginContext {
    pub fn new() -> Self {
        Self {
            working_directory: std::env::current_dir().unwrap_or_default(),
            home_directory: dirs_fallback(),
            config_directory: config_dir(),
            data: HashMap::new(),
        }
    }
}

fn dirs_fallback() -> PathBuf {
    std::env::var("HOME")
        .or_else(|_| std::env::var("USERPROFILE"))
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from("."))
}

fn config_dir() -> PathBuf {
    let mut p = dirs_fallback();
    p.push(".config");
    p.push("jedashboard");
    p
}

/// A registry that holds loaded plugins.
#[derive(Default)]
pub struct PluginRegistry {
    plugins: Vec<Box<dyn Plugin>>,
}

impl PluginRegistry {
    pub fn new() -> Self {
        Self::default()
    }

    /// Register a plugin.
    pub fn register(&mut self, plugin: Box<dyn Plugin>) {
        self.plugins.push(plugin);
    }

    /// Execute all registered plugins and collect results.
    pub fn execute_all(&self) -> Vec<PluginResult> {
        let ctx = PluginContext::new();
        self.plugins.iter().map(|p| p.execute(&ctx)).collect()
    }

    /// Number of registered plugins.
    pub fn len(&self) -> usize {
        self.plugins.len()
    }

    /// Whether no plugins are registered.
    pub fn is_empty(&self) -> bool {
        self.plugins.is_empty()
    }

    /// Iterator over plugin IDs.
    pub fn plugin_ids(&self) -> Vec<String> {
        self.plugins.iter().map(|p| p.id().to_string()).collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    struct TestPlugin;

    impl Plugin for TestPlugin {
        fn id(&self) -> &str {
            "test"
        }
        fn name(&self) -> &str {
            "Test"
        }
        fn version(&self) -> &str {
            "1.0"
        }
        fn execute(&self, _ctx: &PluginContext) -> PluginResult {
            PluginResult {
                section_name: "test".into(),
                section_title: "Test Section".into(),
                detections: vec![PluginDetection {
                    key: "a".into(),
                    display: "value".into(),
                }],
                after_section: None,
                error: None,
            }
        }
    }

    #[test]
    fn registry_register_and_execute() {
        let mut reg = PluginRegistry::new();
        reg.register(Box::new(TestPlugin));
        assert_eq!(reg.len(), 1);
        let results = reg.execute_all();
        assert_eq!(results.len(), 1);
        assert_eq!(results[0].section_name, "test");
    }
}
