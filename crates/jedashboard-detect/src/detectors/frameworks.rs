use crate::common::*;
use crate::traits::*;
use serde_json::json;
use std::path::Path;

pub struct FrameworksDetector;

impl Default for FrameworksDetector {
    fn default() -> Self {
        Self
    }
}

#[async_trait::async_trait]
impl Detector for FrameworksDetector {
    fn meta(&self) -> DetectorMeta {
        DetectorMeta {
            id: DetectorId::new("frameworks"),
            name: "Frameworks".into(),
            networked: false,
            always_available: true,
            categories: vec![DetectorCategory::Framework],
        }
    }

    async fn detect(&self, _cache: &mut DetectionCache) -> DetectionResult {
        let cwd = std::env::current_dir().unwrap_or_default();
        let mut detections = Vec::new();

        detections.push(detect_project_type(&cwd));
        detections.push(detect_package_json_frameworks("node", &cwd));
        detections.push(detect_cargo_project(&cwd));
        detections.push(detect_go_project(&cwd));
        detections.push(detect_python_project(&cwd));
        detections.push(detect_dotnet_project(&cwd));

        DetectionResult {
            detector_id: self.meta().id,
            section_name: "frameworks".into(),
            section_title: "Frameworks".into(),
            detections,
            error: None,
            duration_ms: 0.0,
        }
    }
}

fn detect_project_type(cwd: &Path) -> Detection {
    let kind = if cwd.join("package.json").exists() {
        "Node.js"
    } else if cwd.join("Cargo.toml").exists() {
        "Rust"
    } else if cwd.join("go.mod").exists() {
        "Go"
    } else if cwd.join("pyproject.toml").exists() || cwd.join("setup.py").exists() {
        "Python"
    } else if cwd.join("pom.xml").exists() {
        "Java/Maven"
    } else if cwd.join("build.gradle").exists() || cwd.join("build.gradle.kts").exists() {
        "Java/Gradle"
    } else if cwd.join("CMakeLists.txt").exists() {
        "C/C++"
    } else if cwd.join(".csproj").exists() || find_csproj(cwd).is_some() {
        ".NET"
    } else if cwd.join("mix.exs").exists() {
        "Elixir"
    } else if cwd.join("composer.json").exists() {
        "PHP"
    } else {
        "Unknown"
    };

    Detection {
        key: "project_type".into(),
        value: json!(kind),
        display: kind.to_string(),
        icon: None,
    }
}

fn find_csproj(dir: &Path) -> Option<std::path::PathBuf> {
    if let Ok(entries) = std::fs::read_dir(dir) {
        for entry in entries.flatten() {
            let p = entry.path();
            if p.extension().map_or(false, |e| e == "csproj") {
                return Some(p);
            }
        }
    }
    None
}

fn detect_package_json_frameworks(label: &str, dir: &Path) -> Detection {
    let pkg = read_package_json(dir);
    let pkg = match pkg {
        Some(p) => p,
        None => {
            return Detection {
                key: "node_frameworks".into(),
                value: json!(null),
                display: String::new(),
                icon: None,
            }
        }
    };

    let deps = pkg.get("dependencies").and_then(|d| d.as_object());
    let dev_deps = pkg.get("devDependencies").and_then(|d| d.as_object());

    let mut found = Vec::new();
    let all_deps = deps.iter().chain(dev_deps.iter());

    let known: &[(&str, &str)] = &[
        ("react", "React"),
        ("next", "Next.js"),
        ("vue", "Vue"),
        ("nuxt", "Nuxt"),
        ("svelte", "Svelte"),
        ("astro", "Astro"),
        ("solid-js", "SolidJS"),
        ("angular", "Angular"),
        ("express", "Express"),
        ("fastify", "Fastify"),
        ("hono", "Hono"),
        ("koa", "Koa"),
        ("nestjs", "NestJS"),
        ("tauri", "Tauri"),
        ("electron", "Electron"),
        ("tailwindcss", "Tailwind CSS"),
        ("daisyui", "DaisyUI"),
        ("shadcn-ui", "shadcn/ui"),
        ("unocss", "UnoCSS"),
        ("prisma", "Prisma"),
        ("drizzle-orm", "Drizzle ORM"),
        ("mongoose", "Mongoose"),
    ];

    for dep_map in all_deps {
        for (key, display) in known {
            if dep_map.contains_key(*key) {
                let version = dep_map.get(*key).and_then(|v| v.as_str()).unwrap_or("");
                found.push(format!("{display} {version}"));
            }
        }
    }

    Detection {
        key: "package_frameworks".into(),
        value: json!(found),
        display: found.join(", "),
        icon: None,
    }
}

fn detect_cargo_project(dir: &Path) -> Detection {
    let path = dir.join("Cargo.toml");
    let contents = match try_read_file(&path) {
        Some(c) => c,
        None => return empty_detection("cargo_project"),
    };

    let name = contents
        .lines()
        .find(|l| l.trim().starts_with("name"))
        .and_then(|l| l.split('=').nth(1))
        .map(|s| s.trim().trim_matches('"').to_string())
        .unwrap_or_default();

    let edition = contents
        .lines()
        .find(|l| l.trim().starts_with("edition"))
        .and_then(|l| l.split('=').nth(1))
        .map(|s| s.trim().trim_matches('"').to_string())
        .unwrap_or_default();

    let dep_count = contents
        .lines()
        .filter(|l| l.contains("=") && l.contains("\""))
        .count()
        .saturating_sub(5);

    Detection {
        key: "cargo_project".into(),
        value: json!({"name": name, "edition": edition, "deps": dep_count}),
        display: if name.is_empty() {
            "Cargo.toml found".into()
        } else {
            format!("{name} (edition {edition}, {dep_count} deps)")
        },
        icon: None,
    }
}

fn detect_go_project(dir: &Path) -> Detection {
    let path = dir.join("go.mod");
    let contents = match try_read_file(&path) {
        Some(c) => c,
        None => return empty_detection("go_project"),
    };

    let module = contents
        .lines()
        .find(|l| l.starts_with("module"))
        .and_then(|l| l.split_whitespace().nth(1))
        .unwrap_or("")
        .to_string();

    let go_version = contents
        .lines()
        .find(|l| l.starts_with("go "))
        .and_then(|l| l.split_whitespace().nth(1))
        .unwrap_or("")
        .to_string();

    Detection {
        key: "go_project".into(),
        value: json!({"module": module, "go_version": go_version}),
        display: if module.is_empty() {
            "go.mod found".into()
        } else {
            format!("{module} (go {go_version})")
        },
        icon: None,
    }
}

fn detect_python_project(dir: &Path) -> Detection {
    let path = dir.join("pyproject.toml");
    let contents = match try_read_file(&path) {
        Some(c) => c,
        None => return empty_detection("python_project"),
    };

    let name = contents
        .lines()
        .find(|l| l.trim().starts_with("name"))
        .and_then(|l| l.split('=').nth(1))
        .map(|s| s.trim().trim_matches('"').to_string())
        .unwrap_or_default();

    let py_version = contents
        .lines()
        .find(|l| l.contains("requires-python"))
        .and_then(|l| l.split('=').nth(1))
        .map(|s| s.trim().trim_matches('"').to_string())
        .unwrap_or_default();

    Detection {
        key: "python_project".into(),
        value: json!({"name": name, "python": py_version}),
        display: if name.is_empty() {
            "pyproject.toml found".into()
        } else {
            format!("{name} (python {py_version})")
        },
        icon: None,
    }
}

fn detect_dotnet_project(dir: &Path) -> Detection {
    if let Some(csproj) = find_csproj(dir) {
        let contents = try_read_file(&csproj).unwrap_or_default();
        let target = contents
            .lines()
            .find(|l| l.contains("TargetFramework"))
            .and_then(|l| l.split('>').nth(1))
            .and_then(|l| l.split('<').next())
            .unwrap_or("unknown")
            .to_string();

        Detection {
            key: "dotnet_project".into(),
            value: json!({"framework": &target}),
            display: format!(".NET ({target})"),
            icon: None,
        }
    } else {
        empty_detection("dotnet_project")
    }
}

fn empty_detection(key: &str) -> Detection {
    Detection {
        key: key.into(),
        value: json!(null),
        display: String::new(),
        icon: None,
    }
}
