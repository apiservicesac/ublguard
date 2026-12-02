//! Walks the text of an expression, telling which characters sit at its top level.

/// Reads an XPath expression character by character, outside quotes and brackets.
pub struct TextScanner<'text> {
    text: &'text str,
}

impl<'text> TextScanner<'text> {
    /// A scanner over the text of an expression.
    #[must_use]
    pub fn over(text: &'text str) -> Self {
        Self { text }
    }

    /// The pieces between each top-level `separator`, trimmed.
    #[must_use]
    pub fn split_top_level(&self, separator: char) -> Vec<&'text str> {
        let mut pieces = Vec::new();
        let mut start = 0;
        for (index, character) in self.top_level_characters() {
            if character == separator {
                pieces.push(self.text[start..index].trim());
                start = index + character.len_utf8();
            }
        }
        pieces.push(self.text[start..].trim());
        pieces
    }

    /// Byte offsets of the characters outside string literals.
    #[must_use]
    pub fn unquoted_offsets(&self) -> Vec<usize> {
        let mut offsets = Vec::new();
        let mut quote: Option<char> = None;
        for (index, character) in self.text.char_indices() {
            match quote {
                Some(open) if character == open => quote = None,
                Some(_) => {}
                None if character == '\'' || character == '"' => quote = Some(character),
                None => offsets.push(index),
            }
        }
        offsets
    }

    /// Names of the variables the expression refers to, in order of first use.
    #[must_use]
    pub fn variable_references(&self) -> Vec<String> {
        let mut names: Vec<String> = Vec::new();
        for offset in self.unquoted_offsets() {
            if !self.text[offset..].starts_with('$') {
                continue;
            }
            let name: String = self.text[offset + 1..]
                .chars()
                .take_while(|character| {
                    character.is_alphanumeric() || matches!(character, '-' | '_' | '.' | ':')
                })
                .collect();
            if !name.is_empty() && !names.contains(&name) {
                names.push(name);
            }
        }
        names
    }

    /// Byte offset of the parenthesis closing the one just before `start`.
    #[must_use]
    pub fn closing_parenthesis(&self, start: usize) -> Option<usize> {
        let mut depth = 1_usize;
        let mut quote: Option<char> = None;
        for (index, character) in self.text[start..].char_indices() {
            match quote {
                Some(open) if character == open => quote = None,
                Some(_) => {}
                None => match character {
                    '\'' | '"' => quote = Some(character),
                    '(' => depth += 1,
                    ')' => {
                        depth -= 1;
                        if depth == 0 {
                            return Some(start + index);
                        }
                    }
                    _ => {}
                },
            }
        }
        None
    }

    fn top_level_characters(&self) -> Vec<(usize, char)> {
        let mut found = Vec::new();
        let mut depth = 0_usize;
        let mut quote: Option<char> = None;
        for (index, character) in self.text.char_indices() {
            match quote {
                Some(open) if character == open => quote = None,
                Some(_) => {}
                None => match character {
                    '\'' | '"' => quote = Some(character),
                    '(' | '[' => depth += 1,
                    ')' | ']' => depth = depth.saturating_sub(1),
                    _ if depth == 0 => found.push((index, character)),
                    _ => {}
                },
            }
        }
        found
    }
}
