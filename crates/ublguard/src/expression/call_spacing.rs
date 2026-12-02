//! Removes the space XPath allows between a function name and its parenthesis, which sxd-xpath rejects.

use super::text_scanner::TextScanner;
use crate::constants::XPathOperators;

/// Writes `not (x)` as `not(x)`, leaving operators such as `and (x)` alone.
pub struct CallSpacing;

impl CallSpacing {
    /// The expression with function calls written tight.
    #[must_use]
    pub fn tightened(text: &str) -> String {
        let unquoted = TextScanner::over(text).unquoted_offsets();
        let mut removed = vec![false; text.len()];
        for offset in &unquoted {
            if !text[*offset..].starts_with('(') {
                continue;
            }
            let before = &text[..*offset];
            let trimmed = before.trim_end();
            if trimmed.len() == before.len() {
                continue;
            }
            let word_start = trimmed
                .char_indices()
                .rev()
                .take_while(|(_, character)| {
                    character.is_alphanumeric() || matches!(character, '-' | '_' | '.' | ':')
                })
                .last()
                .map(|(index, _)| index);
            let Some(word_start) = word_start else {
                continue;
            };
            let word = &trimmed[word_start..];
            let is_operator = XPathOperators::NAMED.contains(&word);
            let is_variable = trimmed[..word_start].ends_with('$');
            if is_operator
                || is_variable
                || word
                    .chars()
                    .next()
                    .is_some_and(|first| first.is_ascii_digit())
            {
                continue;
            }
            for flag in &mut removed[trimmed.len()..*offset] {
                *flag = true;
            }
        }
        text.char_indices()
            .filter(|(index, _)| !removed[*index])
            .map(|(_, character)| character)
            .collect()
    }
}
