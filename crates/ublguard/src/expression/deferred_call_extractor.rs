//! Finds the calls XPath 1.0 cannot run on its own and puts variables in their place.

use super::deferred_call::DeferredFunction;
use super::text_scanner::TextScanner;
use crate::constants::DeferredFunctionNames;

/// A call found in the text: what it calls, its argument, and the variable now in its place.
pub struct ExtractedCall {
    /// Which call it was.
    pub function: DeferredFunction,
    /// The text of its argument.
    pub argument: String,
    /// Name of the variable that took its place.
    pub variable: String,
}

/// Rewrites an expression so each deferred call becomes a variable reference.
pub struct DeferredCallExtractor;

impl DeferredCallExtractor {
    /// The rewritten text and the calls taken out of it, in order.
    #[must_use]
    pub fn extract(text: &str) -> (String, Vec<ExtractedCall>) {
        let mut rewritten = String::with_capacity(text.len());
        let mut calls = Vec::new();
        let scanner = TextScanner::over(text);
        let unquoted = scanner.unquoted_offsets();
        let mut copied_until = 0;
        for offset in unquoted {
            if offset < copied_until {
                continue;
            }
            let Some((function, name)) = Self::call_at(text, offset) else {
                continue;
            };
            let argument_start = offset + name.len() + 1;
            let Some(argument_end) = scanner.closing_parenthesis(argument_start) else {
                continue;
            };
            let variable = format!("{}{}", DeferredFunctionNames::VARIABLE_PREFIX, calls.len());
            rewritten.push_str(&text[copied_until..offset]);
            rewritten.push('$');
            rewritten.push_str(&variable);
            calls.push(ExtractedCall {
                function,
                argument: text[argument_start..argument_end].trim().to_owned(),
                variable,
            });
            copied_until = argument_end + 1;
        }
        rewritten.push_str(&text[copied_until..]);
        (rewritten, calls)
    }

    fn call_at(text: &str, offset: usize) -> Option<(DeferredFunction, &'static str)> {
        let candidates = [
            (DeferredFunction::Document, DeferredFunctionNames::DOCUMENT),
            (
                DeferredFunction::DynamicEvaluation,
                DeferredFunctionNames::DYNAMIC_EVALUATION,
            ),
        ];
        let preceded_by_name = text[..offset]
            .chars()
            .next_back()
            .is_some_and(Self::is_name_character);
        if preceded_by_name {
            return None;
        }
        candidates.into_iter().find(|(_, name)| {
            let rest = &text[offset..];
            rest.strip_prefix(name)
                .is_some_and(|after| after.starts_with('('))
        })
    }

    fn is_name_character(character: char) -> bool {
        character.is_alphanumeric() || matches!(character, '-' | '_' | '.' | ':' | '$')
    }
}
