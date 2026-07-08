mod ai;
mod databases;
mod frameworks;
mod git;
mod github;
mod languages;
mod system;
mod vercel;

pub use ai::AiDetector;
pub use databases::DatabasesDetector;
pub use frameworks::FrameworksDetector;
pub use git::GitDetector;
pub use github::GitHubDetector;
pub use languages::LanguagesDetector;
pub use system::SystemDetector;
pub use vercel::VercelDetector;

use crate::{Detector, Scheduler, SchedulerConfig};

/// Create the default scheduler with all built-in detectors registered.
pub fn create_default_scheduler(config: SchedulerConfig) -> Scheduler {
    let mut s = Scheduler::new(config);
    s.register(Box::<SystemDetector>::default());
    s.register(Box::<GitDetector>::default());
    s.register(Box::<GitHubDetector>::default());
    s.register(Box::<LanguagesDetector>::default());
    s.register(Box::<FrameworksDetector>::default());
    s.register(Box::<DatabasesDetector>::default());
    s.register(Box::<AiDetector>::default());
    s.register(Box::<VercelDetector>::default());
    s
}
