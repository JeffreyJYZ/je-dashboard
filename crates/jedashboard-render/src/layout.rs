/// Column layout engine for responsive dashboard rendering.
use std::cmp;

pub struct Layout {
    pub width: u16,
    pub inner_width: u16,
    pub column_count: u16,
    columns: Vec<Vec<String>>,
}

impl Layout {
    pub fn new(terminal_width: u16, min_full: u16, min_compact: u16) -> Self {
        let columns = if terminal_width >= min_full {
            3
        } else if terminal_width >= min_compact {
            2
        } else {
            1
        };

        let inner = terminal_width.saturating_sub(4); // border + padding
        let inner = cmp::max(inner, 20);

        let col_count = cmp::min(columns, cmp::max(inner / 20, 1));

        Self {
            width: terminal_width,
            inner_width: inner,
            column_count: col_count,
            columns: (0..col_count).map(|_| Vec::new()).collect(),
        }
    }

    /// Add a line, distributing across columns round-robin.
    pub fn add(&mut self, line: String) {
        if self.columns.is_empty() {
            return;
        }
        // find shortest column
        let idx = self
            .columns
            .iter()
            .enumerate()
            .min_by_key(|(_, col)| col.len())
            .map(|(i, _)| i)
            .unwrap_or(0);
        self.columns[idx].push(line);
    }

    /// Column width computed from inner_width / column_count.
    pub fn column_width(&self) -> u16 {
        if self.column_count == 0 {
            return 20;
        }
        cmp::max(self.inner_width / self.column_count, 16)
    }

    /// Render all columns into a flat list of strings.
    pub fn render(&self) -> Vec<String> {
        if self.columns.is_empty() {
            return Vec::new();
        }

        let col_width = self.column_width() as usize;
        let max_rows = self.columns.iter().map(|c| c.len()).max().unwrap_or(0);
        let mut output = Vec::with_capacity(max_rows);

        for row_idx in 0..max_rows {
            let mut row = String::with_capacity(self.inner_width as usize);
            for (col_idx, col) in self.columns.iter().enumerate() {
                let content = col.get(row_idx).map(|s| s.as_str()).unwrap_or("");
                let visible = super::visible_length(content);
                let padding = col_width.saturating_sub(visible);
                row.push_str(content);
                for _ in 0..padding {
                    row.push(' ');
                }
                if col_idx < self.columns.len() - 1 {
                    row.push_str("  ");
                }
            }
            output.push(row);
        }

        output
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_layout_single_column_narrow() {
        let layout = Layout::new(50, 100, 60);
        assert_eq!(layout.column_count, 1);
    }

    #[test]
    fn test_layout_two_column_medium() {
        let layout = Layout::new(70, 100, 60);
        assert_eq!(layout.column_count, 2);
    }

    #[test]
    fn test_layout_three_column_wide() {
        let layout = Layout::new(120, 100, 60);
        assert_eq!(layout.column_count, 3);
    }

    #[test]
    fn test_add_and_render() {
        let mut layout = Layout::new(120, 100, 60);
        layout.add("line1".into());
        layout.add("line2".into());
        layout.add("line3".into());
        let rendered = layout.render();
        assert_eq!(rendered.len(), 1);
    }

    #[test]
    fn test_column_width_minimum() {
        let layout = Layout::new(120, 100, 60);
        assert!(layout.column_width() >= 16);
    }
}
