use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::fmt;
use std::time::Duration;

/// Unique identifier for a detector.
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct DetectorId(pub String);

impl DetectorId {
    pub fn new(name: &'static str) -> Self {
        Self(String::from(name))
    }
}

impl fmt::Display for DetectorId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.0)
    }
}

/// Categories of detectors for scheduling grouping.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum DetectorCategory {
    System,
    Language,
    Framework,
    Database,
    Cloud,
    Editor,
    Vcs,
    Service,
    Other,
}

/// Metadata about a detector.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DetectorMeta {
    pub id: DetectorId,
    pub name: String,
    /// Whether this detector depends on network / external APIs (slow).
    pub networked: bool,
    /// Whether this detector is always available or conditional.
    pub always_available: bool,
    /// Categories this detector belongs to.
    pub categories: Vec<DetectorCategory>,
}

/// A single key-value detection result.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Detection {
    pub key: String,
    pub value: serde_json::Value,
    pub display: String,
    pub icon: Option<String>,
}

/// The output of a single detector run.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DetectionResult {
    pub detector_id: DetectorId,
    pub section_name: String,
    pub section_title: String,
    pub detections: Vec<Detection>,
    #[serde(skip)]
    pub error: Option<String>,
    pub duration_ms: f64,
}

/// The core trait that every detector must implement.
#[async_trait::async_trait]
pub trait Detector: Send + Sync {
    /// Return metadata about this detector.
    fn meta(&self) -> DetectorMeta;

    /// Run detection. Called by the scheduler with a shared cache if available.
    async fn detect(&self, cache: &mut DetectionCache) -> DetectionResult;
}

/// Thread-safe, shared cache for detector results.
pub type DetectionCache = HashMap<String, serde_json::Value>;

/// Configuration for the detector scheduler.
#[derive(Debug, Clone)]
pub struct SchedulerConfig {
    /// Max concurrently executing detectors.
    pub max_concurrency: usize,
    /// Timeout per individual detector.
    pub per_detector_timeout: Duration,
    /// Overall timeout for all detectors.
    pub total_timeout: Duration,
}

impl Default for SchedulerConfig {
    fn default() -> Self {
        Self {
            max_concurrency: 12,
            per_detector_timeout: Duration::from_secs(10),
            total_timeout: Duration::from_secs(30),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DetectError {
    TimedOut,
    Internal,
}

use std::sync::Arc;

/// The scheduler runs all registered detectors concurrently.
pub struct Scheduler {
    #[allow(dead_code)]
    config: SchedulerConfig,
    detectors: Vec<Arc<Box<dyn Detector>>>,
}

impl Scheduler {
    pub fn new(config: SchedulerConfig) -> Self {
        Self {
            config,
            detectors: Vec::new(),
        }
    }

    /// Register a detector.
    pub fn register(&mut self, detector: Box<dyn Detector>) {
        self.detectors.push(Arc::new(detector));
    }

    /// Returns references to registered detectors.
    pub fn detectors(&self) -> &[Arc<Box<dyn Detector>>] {
        &self.detectors
    }

    /// Run all registered detectors concurrently.
    /// Collects results into a Vec<DetectionResult>.
    pub async fn run_all(&self) -> Vec<DetectionResult> {
        let mut handles = Vec::with_capacity(self.detectors.len());

        for detector in &self.detectors {
            let d = Arc::clone(detector);
            let meta = d.meta();
            let handle = tokio::spawn(async move {
                let start = tokio::time::Instant::now();
                let result = d.detect(&mut DetectionCache::new()).await;
                let elapsed = start.elapsed().as_secs_f64() * 1000.0;
                let mut result = result;
                result.duration_ms = elapsed;
                (meta.id, result)
            });

            handles.push(handle);
        }

        let mut results = Vec::with_capacity(handles.len());
        for handle in handles {
            match handle.await {
                Ok((_id, result)) => results.push(result),
                Err(e) => {
                    tracing::error!("detector task panicked: {e}");
                }
            }
        }
        results
    }
}
