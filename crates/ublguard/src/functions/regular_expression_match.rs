//! `regexp:match` and `matches`: whether a text contains a match of a pattern.

use std::rc::Rc;

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

use super::pattern_cache::PatternCache;

/// Tells whether the text has a match, with the flags `i` for case and the rest ignored.
pub struct RegularExpressionMatch {
    patterns: Rc<PatternCache>,
}

impl RegularExpressionMatch {
    /// The function, compiling patterns through the shared cache.
    #[must_use]
    pub fn new(patterns: Rc<PatternCache>) -> Self {
        Self { patterns }
    }
}

impl Function for RegularExpressionMatch {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        arguments.at_least(2)?;
        arguments.at_most(3)?;
        let flags = if arguments.len() == 3 {
            arguments.pop_string()?
        } else {
            String::new()
        };
        let pattern = arguments.pop_string()?;
        let text = arguments.pop_string()?;
        let regex = self
            .patterns
            .compiled(&pattern, flags.contains('i'))
            .map_err(Error::Other)?;
        let found = regex
            .is_match(&text)
            .map_err(|error| Error::Other(error.to_string()))?;
        Ok(Value::Boolean(found))
    }
}
