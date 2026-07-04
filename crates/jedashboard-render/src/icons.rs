use std::collections::HashMap;
use std::sync::LazyLock;

pub type IconMap = HashMap<&'static str, (char, &'static str)>;

static ICONS: LazyLock<IconMap> = LazyLock::new(|| {
    let mut map = HashMap::new();

    // Brands
    map.insert("node", ('\u{e718}', "N"));
    map.insert("rust", ('\u{e7a8}', "R"));
    map.insert("python", ('\u{e73c}', "P"));
    map.insert("go", ('\u{e626}', "G"));
    map.insert("java", ('\u{e738}', "J"));
    map.insert("dotnet", ('\u{e77f}', "D"));
    map.insert("ruby", ('\u{e739}', "Rb"));
    map.insert("bun", ('\u{e7a7}', "B"));
    map.insert("deno", ('\u{e628}', "D"));
    map.insert("rustc", ('\u{e7a8}', "Rs"));
    map.insert("rustup", ('\u{1f6a0}', "Ru"));
    map.insert("gcc", ('\u{e646}', "CC"));
    map.insert("g++", ('\u{e646}', "C++"));
    map.insert("pip", ('\u{e73c}', "Pi"));
    map.insert("pnpm", ('\u{e71e}', "Pn"));
    map.insert("npm", ('\u{e71e}', "NP"));
    map.insert("yarn", ('\u{e71e}', "YA"));
    map.insert("javac", ('\u{e738}', "JC"));
    map.insert("clang", ('\u{e646}', "CL"));
    map.insert("cmake", ('\u{e646}', "CM"));
    map.insert("php", ('\u{e73d}', "Ph"));
    map.insert("ruby", ('\u{e739}', "Rb"));
    map.insert("perl", ('\u{e73d}', "Pl"));
    map.insert("zig", ('\u{1f6a0}', "Zg"));
    map.insert("docker", ('\u{e7b0}', "Dk"));
    map.insert("kubernetes", ('\u{f10fe}', "K8s"));
    map.insert("terraform", ('\u{f1062}', "Tf"));
    map.insert("aws", ('\u{e7ad}', "AW"));
    map.insert("azure", ('\u{ebd2}', "Az"));
    map.insert("gcp", ('\u{e7b2}', "GC"));
    map.insert("vercel", ('\u{25B2}', "v"));
    map.insert("github", ('\u{ebd7}', "GH"));
    map.insert("opencode", ('\u{e606}', "OC"));
    map.insert("codex", ('\u{e70c}', "CX"));
    map.insert("openrouter", ('\u{e71d}', "OR"));
    map.insert("git", ('\u{e702}', "Gt"));

    // Languages
    map.insert("language", ('\u{e62e}', "~"));
    map.insert("compiler", ('\u{e6b3}', ">>"));

    // Git
    map.insert("git_branch", ('\u{e725}', "B>"));
    map.insert("git_commit", ('\u{e727}', "C>"));
    map.insert("git_ahead", ('\u{e728}', "+"));
    map.insert("git_behind", ('\u{e729}', "-"));
    map.insert("git_staged", ('\u{e72a}', "S"));
    map.insert("git_modified", ('\u{e72b}', "M"));
    map.insert("git_untracked", ('\u{e72c}', "U"));
    map.insert("git_conflict", ('\u{e72d}', "X"));

    // System
    map.insert("cpu", ('\u{e6ac}', "CPU"));
    map.insert("memory", ('\u{e6a6}', "MEM"));
    map.insert("disk", ('\u{f0a0}', "DSK"));
    map.insert("battery", ('\u{f1e6}', "BAT"));
    map.insert("battery_charge", ('\u{e624}', "+"));
    map.insert("network", ('\u{e70f}', "NET"));
    map.insert("time", ('\u{e641}', "@"));
    map.insert("uptime", ('\u{e64a}', "UP"));
    map.insert("user", ('\u{e61d}', "U>"));
    map.insert("host", ('\u{e715}', "H>"));
    map.insert("terminal", ('\u{e795}', ">_"));
    map.insert("shell", ('\u{e62a}', "$"));

    // Platforms
    map.insert("windows", ('\u{e70f}', "Win"));
    map.insert("linux", ('\u{e712}', "Linux"));
    map.insert("macos", ('\u{e711}', "Mac"));
    map.insert("apple", ('\u{e711}', "Mac"));

    // Database
    map.insert("database", ('\u{e706}', "DB"));
    map.insert("postgres", ('\u{e76e}', "Pg"));
    map.insert("mysql", ('\u{e704}', "My"));
    map.insert("redis", ('\u{e74d}', "Rd"));
    map.insert("mongodb", ('\u{1f4c2}', "Mg"));
    map.insert("sqlite", ('\u{e7c4}', "Sq"));

    // Editors
    map.insert("editor", ('\u{e79e}', "Ed"));
    map.insert("vscode", ('\u{e70c}', "VS"));
    map.insert("vim", ('\u{e62b}', "Vi"));
    map.insert("neovim", ('\u{e62b}', "NV"));

    // Package managers
    map.insert("package", ('\u{e687}', "PKG"));
    map.insert("npm", ('\u{e71e}', "NP"));
    map.insert("pnpm", ('\u{e71e}', "PP"));
    map.insert("yarn", ('\u{e71e}', "YN"));
    map.insert("cargo", ('\u{e7a8}', "CG"));

    // Cloud
    map.insert("cloud", ('\u{e753}', "CL"));

    // Status
    map.insert("ok", ('\u{e644}', "OK"));
    map.insert("warn", ('\u{e62f}', "!!"));
    map.insert("error", ('\u{e615}', "XX"));
    map.insert("info", ('\u{e652}', "i"));
    map.insert("busy", ('\u{f527}', ".."));
    map.insert("none", ('\u{e65f}', "--"));

    // Misc
    map.insert("gear", ('\u{e75a}', "*"));
    map.insert("search", ('\u{e626}', "?"));
    map.insert("link", ('\u{e71d}', "->"));
    map.insert("folder", ('\u{e5fe}', "[]"));
    map.insert("file", ('\u{e60b}', "="));
    map.insert("rocket", ('\u{f135}', "^"));
    map.insert("fire", ('\u{f531}', "!"));
    map.insert("star", ('\u{e60c}', "*"));
    map.insert("lock", ('\u{e61b}', "L"));
    map.insert("key", ('\u{e61a}', "K"));

    // Section-name fallbacks
    map.insert("system", ('\u{e6ac}', "SYS"));
    map.insert("languages", ('\u{e62e}', "LNG"));
    map.insert("frameworks", ('\u{e646}', "FWK"));
    map.insert("git", ('\u{e702}', "GIT"));
    map.insert("github", ('\u{ebd7}', "GH"));
    map.insert("tools", ('\u{e757}', "TO"));
    map.insert("ai", ('\u{e62e}', "AI"));
    map.insert("openai", ('\u{e62e}', "AI"));
    map.insert("anthropic", ('\u{e62e}', "AN"));
    map.insert("google_ai", ('\u{e62e}', "G"));
    map.insert("ollama", ('\u{e62e}', "OL"));
    map.insert("mistral", ('\u{e62e}', "MI"));
    map.insert("huggingface", ('\u{f0c2}', "HF"));
    map.insert("cohere", ('\u{e62e}', "CO"));
    map.insert("github_models", ('\u{ebd7}', "GM"));
    map.insert("vercel", ('\u{25B2}', "v"));

    map
});

/// Get the full icon map reference (cached static).
pub fn load_icons() -> &'static IconMap {
    &ICONS
}

/// Look up an icon. Returns (codepoint, fallback_char).
pub fn get_icon(name: &str) -> Option<(char, &'static str)> {
    ICONS.get(name).copied()
}

/// Get the icon codepoint or fallback as a string.
pub fn icon_glyph(name: &str, nerd_font: bool) -> String {
    if let Some((cp, fallback)) = get_icon(name) {
        if nerd_font {
            cp.to_string()
        } else {
            fallback.to_string()
        }
    } else {
        "?".to_string()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_icon_map_has_entries() {
        let map = load_icons();
        assert!(map.len() > 50);
    }

    #[test]
    fn test_known_icons_present() {
        let map = load_icons();
        assert!(map.contains_key("node"));
        assert!(map.contains_key("rust"));
        assert!(map.contains_key("python"));
        assert!(map.contains_key("go"));
    }

    #[test]
    fn test_get_icon_unknown() {
        assert!(get_icon("no_such_icon").is_none());
    }

    #[test]
    fn test_icon_glyph_nerd_font() {
        let glyph = icon_glyph("rust", true);
        assert!(!glyph.is_empty());
        assert_ne!(glyph, "R"); // Should be Nerd Font char, not fallback
    }

    #[test]
    fn test_icon_glyph_fallback() {
        let glyph = icon_glyph("rust", false);
        assert_eq!(glyph, "R");
    }
}
