use crate::themes::ThemeMap;
use crate::{hex_to_color, visible_length};

const BOX_CORNERS: [char; 4] = ['╭', '╮', '╰', '╯'];
const BOX_H: char = '─';
const BOX_V: char = '│';

/// ANSI escape helpers.
pub fn ansi_fg(hex: &str) -> String {
    let hex = hex.trim_start_matches('#');
    if hex.len() != 6 {
        return String::new();
    }
    let r = u8::from_str_radix(&hex[0..2], 16).unwrap_or(255);
    let g = u8::from_str_radix(&hex[2..4], 16).unwrap_or(255);
    let b = u8::from_str_radix(&hex[4..6], 16).unwrap_or(255);
    format!("\x1b[38;2;{r};{g};{b}m")
}

pub fn ansi_reset() -> &'static str {
    "\x1b[0m"
}

pub fn colorize(text: &str, color: &str) -> String {
    format!("{}{text}{}", ansi_fg(color), ansi_reset())
}

/// Render a full dashboard with boxes, colors, and icons.
pub fn render_styled(
    sections: &[crate::section::SectionData],
    theme: &ThemeMap,
    width: u16,
    nerd_font: bool,
) -> String {
    let fg = theme_color(theme, "value");
    let accent = theme_color(theme, "accent");
    let border = theme_color(theme, "border");
    let title_color = theme_color(theme, "section_title");
    let label = theme_color(theme, "label");
    let dimmed = theme_color(theme, "dimmed");

    let inner = width.saturating_sub(4).max(40) as usize;
    let tl = BOX_CORNERS[0];
    let tr = BOX_CORNERS[1];
    let bl = BOX_CORNERS[2];
    let br = BOX_CORNERS[3];
    let h = BOX_H;
    let v = BOX_V;

    let mut out = String::new();

    // Title bar
    let title = " JEDashboard v2 ";
    let title_padded = format!(
        "{title}{}",
        h.to_string().repeat(inner.saturating_sub(title.len()))
    );
    let title_filled = format!("{tl}{}{tr}", colorize(&title_padded, title_color),);
    out.push_str(&title_filled);
    out.push('\n');

    for section in sections {
        if section.lines.is_empty() {
            continue;
        }

        // Section header
        let icon = crate::icon_glyph(&section.icon, nerd_font);
        let header = format!(" {icon} {} ", section.title);
        let remaining = inner.saturating_sub(visible_length(&header) + 2);
        let header_line = format!(
            "{v} {}{} {v}",
            colorize(&header, title_color),
            colorize(&format!("{0:─>1$}", "", remaining), dimmed)
        );
        out.push_str(&header_line);
        out.push('\n');

        // Section lines
        for line in &section.lines {
            let total_width = inner + 2;
            let visible = visible_length(line);
            let padding = total_width.saturating_sub(visible + 2);
            let padded_line = format!("{v} {line}{0: <1$} {v}", "", padding);
            out.push_str(&padded_line);
            out.push('\n');
        }

        // Section separator
        let sep = format!("{v}{0:─<1$}{v}", "", inner);
        out.push_str(&colorize(&sep, border));
        out.push('\n');
    }

    // Bottom corner
    let bottom = format!("{bl}{0:─<1$}{br}", "", inner);
    out.push_str(&colorize(&bottom, border));
    out.push('\n');

    out
}

/// Render a line as: [icon] key: value  (with colors)
pub fn styled_kv(icon: &str, key: &str, value: &str, theme: &ThemeMap, nerd_font: bool) -> String {
    let icon_glyph = crate::icon_glyph(icon, nerd_font);
    let icon_part = colorize(&icon_glyph, theme_color(theme, "accent"));
    let key_part = colorize(key, theme_color(theme, "label"));
    let value_part = colorize(value, theme_color(theme, "value"));
    format!("{icon_part} {key_part}: {value_part}")
}

/// Render a section title line: ── Title ──
pub fn styled_section_title(title: &str, theme: &ThemeMap) -> String {
    let colored = colorize(
        &format!("── {title} ──"),
        theme_color(theme, "section_title"),
    );
    colored
}

fn theme_color(_: &ThemeMap, key: &str) -> &'static str {
    match key {
        "value" => "#E6EDF3",
        "accent" => "#58A6FF",
        "border" => "#30363D",
        "section_title" => "#58A6FF",
        "label" => "#8B949E",
        "dimmed" => "#484F58",
        "section_border" => "#21262D",
        _ => "#C9D1D9",
    }
}
