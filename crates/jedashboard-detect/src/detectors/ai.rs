use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct AiDetector;

impl Default for AiDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for AiDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("ai"),
            name: "AI Ecosystem".into(),
            networked: false,
            always_available: true,
            categories: vec![DetectorCategory::Other],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let mut detections = Vec::new();

        detections.push(check_ai_service(
            "openai",
            "OpenAI",
            "OPENAI_API_KEY",
            &["openai"],
        ));
        detections.push(check_ai_service(
            "anthropic",
            "Anthropic",
            "ANTHROPIC_API_KEY",
            &["anthropic"],
        ));
        detections.push(check_ai_service(
            "google_ai",
            "Google AI",
            "GOOGLE_API_KEY",
            &["google-ai-studio"],
        ));
        detections.push(check_ai_service(
            "cohere",
            "Cohere",
            "COHERE_API_KEY",
            &["cohere"],
        ));
        detections.push(check_ai_service(
            "huggingface",
            "HuggingFace",
            "HF_TOKEN",
            &["huggingface-cli"],
        ));
        detections.push(check_ai_service(
            "ollama",
            "Ollama",
            "OLLAMA_HOST",
            &["ollama"],
        ));
        detections.push(check_ai_service(
            "mistral",
            "Mistral",
            "MISTRAL_API_KEY",
            &["mistral"],
        ));
        detections.push(check_ai_service(
            "github_models",
            "GitHub Models",
            "GITHUB_TOKEN",
            &[],
        ));
        detections.push(check_ai_service(
            "opencode",
            "OpenCode AI",
            "OPENCODE_API_KEY",
            &["opencode"],
        ));
        detections.push(check_ai_service(
            "codex",
            "Codex",
            "CODEX_API_KEY",
            &["codex"],
        ));
        detections.push(check_ai_service(
            "openrouter",
            "OpenRouter",
            "OPENROUTER_API_KEY",
            &[],
        ));

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "ai".into(),
            section_title: "AI Ecosystem".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn check_ai_service(key: &str, display: &str, env_var: &str, clis: &[&str]) -> Detection {
    let has_env = std::env::var(env_var).is_ok();
    let has_cli = clis.iter().any(|c| command_exists(c));
    let configured = has_env || has_cli;

    Detection {
        key: key.into(),
        value: json!({"configured": configured, "has_api_key": has_env, "has_cli": has_cli}),
        display: if configured {
            format!("{display} (configured)")
        } else {
            format!("{display} (not configured)")
        },
        icon: Some(key.into()),
    }
}
