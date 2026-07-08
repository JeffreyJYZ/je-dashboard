use crate::common::*;
use crate::traits::*;
use serde_json::json;

pub struct LanguagesDetector;

impl Default for LanguagesDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for LanguagesDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("languages"),
            name: "Languages".into(),
            networked: false,
            always_available: true,
            categories: vec![DetectorCategory::Language],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let tools = vec![
            detect_node(),
            detect_npm(),
            detect_pnpm(),
            detect_yarn(),
            detect_bun(),
            detect_deno(),
            detect_rustc(),
            detect_cargo(),
            detect_rustup(),
            detect_gcc(),
            detect_gpp(),
            detect_clang(),
            detect_go(),
            detect_python(),
            detect_pip(),
            detect_java(),
            detect_javac(),
            detect_dotnet(),
            detect_zig(),
            detect_php(),
            detect_ruby(),
            detect_perl(),
        ];

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "languages".into(),
            section_title: "Languages & Tools".into(),
            detections: tools,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn detect_node() -> Detection {
    make_tool_detection("node", "node", &["--version"], r"v(\S+)")
}

fn detect_npm() -> Detection {
    make_tool_detection("npm", "npm", &["--version"], r"(\S+)")
}

fn detect_pnpm() -> Detection {
    make_tool_detection("pnpm", "pnpm", &["--version"], r"(\S+)")
}

fn detect_yarn() -> Detection {
    make_tool_detection("yarn", "yarn", &["--version"], r"(\S+)")
}

fn detect_bun() -> Detection {
    make_tool_detection("bun", "bun", &["--version"], r"(\S+)")
}

fn detect_deno() -> Detection {
    make_tool_detection("deno", "deno", &["--version"], r"deno\s+(\S+)")
}

fn detect_rustc() -> Detection {
    make_tool_detection("rustc", "rustc", &["--version"], r"rustc\s+(\S+)")
}

fn detect_cargo() -> Detection {
    make_tool_detection("cargo", "cargo", &["--version"], r"cargo\s+(\S+)")
}

fn detect_rustup() -> Detection {
    make_tool_detection("rustup", "rustup", &["--version"], r"rustup\s+(\S+)")
}

fn detect_gcc() -> Detection {
    make_tool_detection("gcc", "gcc", &["--version"], r"(\d+\.\d+\.\d+)")
}

fn detect_gpp() -> Detection {
    make_tool_detection("g++", "g++", &["--version"], r"(\d+\.\d+\.\d+)")
}

fn detect_clang() -> Detection {
    make_tool_detection("clang", "clang", &["--version"], r"clang\s+version\s+(\S+)")
}

fn detect_go() -> Detection {
    make_tool_detection("go", "go", &["version"], r"go(\S+)")
}

fn detect_python() -> Detection {
    if command_exists("python") {
        make_tool_detection("python", "python", &["--version"], r"Python\s+(\S+)")
    } else {
        make_tool_detection("python", "python3", &["--version"], r"Python\s+(\S+)")
    }
}

fn detect_pip() -> Detection {
    if command_exists("pip") {
        make_tool_detection("pip", "pip", &["--version"], r"pip\s+(\S+)")
    } else {
        make_tool_detection("pip", "pip3", &["--version"], r"pip\s+(\S+)")
    }
}

fn detect_java() -> Detection {
    make_tool_detection("java", "java", &["--version"], r"(\d+\.\d+\.\d+)")
}

fn detect_javac() -> Detection {
    make_tool_detection("javac", "javac", &["--version"], r"javac\s+(\S+)")
}

fn detect_dotnet() -> Detection {
    make_tool_detection("dotnet", "dotnet", &["--version"], r"(\S+)")
}

fn detect_zig() -> Detection {
    make_tool_detection("zig", "zig", &["version"], r"(\S+)")
}

fn detect_php() -> Detection {
    make_tool_detection("php", "php", &["--version"], r"PHP\s+(\S+)")
}

fn detect_ruby() -> Detection {
    make_tool_detection("ruby", "ruby", &["--version"], r"ruby\s+(\S+)")
}

fn detect_perl() -> Detection {
    make_tool_detection("perl", "perl", &["--version"], r"v?(\S+)")
}

fn make_tool_detection(key: &str, name: &str, args: &[&str], pattern: &str) -> Detection {
    let icon = key;
    if !command_exists(name) {
        return Detection {
            key: key.into(),
            value: json!(null),
            display: String::new(),
            icon: Some(icon.into()),
        };
    }
    let version = get_tool_version(name, args, pattern).unwrap_or_else(|| "?".into());
    Detection {
        key: key.into(),
        value: json!(&version),
        display: format!("{name} {version}"),
        icon: Some(icon.into()),
    }
}
