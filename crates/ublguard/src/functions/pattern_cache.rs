//! The regular expressions of the rules, compiled once per run.

use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;

use fancy_regex::{Regex, RegexBuilder};

use super::lookaround_repetition::LookaroundRepetition;

/// Compiles each pattern of the rules the first time it is used.
#[derive(Default)]
pub struct PatternCache {
    compiled: RefCell<HashMap<(String, bool), Rc<Regex>>>,
}

impl PatternCache {
    /// The compiled pattern.
    ///
    /// # Errors
    /// When the pattern is not a valid regular expression, even without repeated lookarounds.
    pub fn compiled(&self, pattern: &str, case_insensitive: bool) -> Result<Rc<Regex>, String> {
        let cache_key = (pattern.to_owned(), case_insensitive);
        if let Some(found) = self.compiled.borrow().get(&cache_key) {
            return Ok(Rc::clone(found));
        }
        let regex = Self::build(pattern, case_insensitive).or_else(|error| {
            LookaroundRepetition::without_repetition(pattern)
                .ok_or_else(|| error.clone())
                .and_then(|rewritten| Self::build(&rewritten, case_insensitive))
        })?;
        let regex = Rc::new(regex);
        self.compiled
            .borrow_mut()
            .insert(cache_key, Rc::clone(&regex));
        Ok(regex)
    }

    fn build(pattern: &str, case_insensitive: bool) -> Result<Regex, String> {
        RegexBuilder::new(pattern)
            .case_insensitive(case_insensitive)
            .build()
            .map_err(|error| error.to_string())
    }
}
