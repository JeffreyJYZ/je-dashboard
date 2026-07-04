mod themes;
mod icons;
mod widgets;
mod layout;
pub mod ansi;
pub mod section;

pub use themes::*;
pub use icons::*;
pub use widgets::*;
pub use layout::*;

use ratatui::style::Color;

/// Convert a hex color string like "#FF00AA" to a ratatui Color.
pub fn hex_to_color(hex: &str) -> Color {
    let hex = hex.trim_start_matches('#');
    if hex.len() != 6 {
        return Color::Reset;
    }
    let r = u8::from_str_radix(&hex[0..2], 16).unwrap_or(255);
    let g = u8::from_str_radix(&hex[2..4], 16).unwrap_or(255);
    let b = u8::from_str_radix(&hex[4..6], 16).unwrap_or(255);
    Color::Rgb(r, g, b)
}

/// Get the visible length of a string, stripping ANSI escapes and counting
/// CJK characters as width 2.
pub fn visible_length(s: &str) -> usize {
    let mut len = 0;
    let mut in_escape = false;
    for c in s.chars() {
        if in_escape {
            if c == 'm' {
                in_escape = false;
            }
            continue;
        }
        if c == '\x1b' {
            in_escape = true;
            continue;
        }
        len += unicode_width::UnicodeWidthChar::width(c).unwrap_or(1);
    }
    len
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_visible_length_ascii() {
        assert_eq!(visible_length("hello"), 5);
    }

    #[test]
    fn test_visible_length_strips_ansi() {
        assert_eq!(visible_length("\x1b[32mhello\x1b[0m"), 5);
    }

    #[test]
    fn test_hex_to_color() {
        let c = hex_to_color("#FF0000");
        assert_eq!(c, Color::Rgb(255, 0, 0));
    }
}
