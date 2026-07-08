use crate::themes::ThemeMap;
use ratatui::{
    layout::{Constraint, Layout as TuiLayout, Rect},
    style::{Style, Stylize},
    text::{Line, Span},
    widgets::{Block, Borders, Paragraph, Wrap},
    Frame,
};

/// Render the full dashboard using the theme map.
pub fn render_dashboard(frame: &mut Frame, lines: &[String], theme: &ThemeMap) {
    let area = frame.area();
    let bg = Style::default().bg(*theme.get("bg").unwrap_or(&ratatui::style::Color::Reset));
    frame.render_widget(Paragraph::new("").style(bg), area);

    let chunks = TuiLayout::default()
        .constraints([Constraint::Length(1), Constraint::Min(0)])
        .split(area);

    let header = Span::styled(
        " JEDashboard v2.0 ",
        Style::default()
            .fg(*theme
                .get("section_title")
                .unwrap_or(&ratatui::style::Color::White))
            .bold(),
    );
    frame.render_widget(Paragraph::new(header), chunks[0]);

    let body = build_body(lines, theme);
    let block = Block::default().borders(Borders::ALL).border_style(
        Style::default().fg(*theme
            .get("border")
            .unwrap_or(&ratatui::style::Color::DarkGray)),
    );
    frame.render_widget(body.block(block), chunks[1]);
}

/// Render a card — a bordered box with a title and content.
pub fn render_card<'a>(title: &'a str, content: Vec<Line<'a>>, theme: &ThemeMap) -> Paragraph<'a> {
    let title_style = Style::default()
        .fg(*theme
            .get("section_title")
            .unwrap_or(&ratatui::style::Color::Cyan))
        .bold();
    let border_style = Style::default().fg(*theme
        .get("section_border")
        .unwrap_or(&ratatui::style::Color::DarkGray));

    Paragraph::new(content)
        .block(
            Block::default()
                .borders(Borders::ALL)
                .title(Span::styled(format!(" {title} "), title_style))
                .border_style(border_style),
        )
        .wrap(Wrap { trim: false })
}

/// Render a key-value line with optional icon.
pub fn kv_line<'a>(
    icon: Option<&'a str>,
    key: &'a str,
    value: &'a str,
    theme: &ThemeMap,
) -> Line<'a> {
    let mut spans = Vec::new();

    if let Some(icon) = icon {
        spans.push(Span::styled(
            format!("{icon} "),
            Style::default().fg(*theme.get("accent").unwrap_or(&ratatui::style::Color::Reset)),
        ));
    }

    spans.push(Span::styled(
        format!("{key}: "),
        Style::default().fg(*theme.get("label").unwrap_or(&ratatui::style::Color::Gray)),
    ));

    spans.push(Span::styled(
        value.to_string(),
        Style::default().fg(*theme.get("value").unwrap_or(&ratatui::style::Color::White)),
    ));

    Line::from(spans)
}

/// Render a table with headers and rows.
pub fn render_table<'a>(
    headers: &[&'a str],
    rows: &[Vec<&'a str>],
    theme: &ThemeMap,
) -> Paragraph<'a> {
    let header_style = Style::default()
        .fg(*theme
            .get("section_title")
            .unwrap_or(&ratatui::style::Color::Cyan))
        .bold();
    let border_style = Style::default().fg(*theme
        .get("section_border")
        .unwrap_or(&ratatui::style::Color::DarkGray));
    let cell_style =
        Style::default().fg(*theme.get("value").unwrap_or(&ratatui::style::Color::White));

    let mut lines: Vec<Line> = Vec::new();

    // header
    let header_line: Vec<Span> = headers
        .iter()
        .map(|h| Span::styled(format!("{h:<20}"), header_style))
        .collect();
    lines.push(Line::from(header_line));
    lines.push(Line::from("—".repeat(headers.len() * 20)));

    // rows
    for row in rows {
        let row_spans: Vec<Span> = row
            .iter()
            .map(|v| Span::styled(format!("{v:<20}"), cell_style))
            .collect();
        lines.push(Line::from(row_spans));
    }

    Paragraph::new(lines).block(
        Block::default()
            .borders(Borders::ALL)
            .border_style(border_style),
    )
}

/// Render the compact mode output — single lines with no box.
pub fn render_compact<'a>(lines: &'a [String], theme: &'a ThemeMap) -> Vec<Line<'a>> {
    let fg = *theme.get("value").unwrap_or(&ratatui::style::Color::White);
    lines
        .iter()
        .map(|l| Line::from(Span::styled(l.as_str(), Style::default().fg(fg))))
        .collect()
}

fn build_body<'a>(lines: &'a [String], theme: &ThemeMap) -> Paragraph<'a> {
    let fg = *theme.get("value").unwrap_or(&ratatui::style::Color::White);
    let text_lines: Vec<Line> = lines
        .iter()
        .map(|l| Line::from(Span::styled(l.as_str(), Style::default().fg(fg))))
        .collect();
    Paragraph::new(text_lines)
}
