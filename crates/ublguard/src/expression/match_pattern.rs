//! The pattern of a template or a key: which nodes it applies to.

use super::compiled_expression::Expression;
use super::expression_compiler::ExpressionCompiler;
use super::text_scanner::TextScanner;
use crate::constants::PatternPriorities;
use crate::error::UblguardResult;

/// An XSLT pattern, as the expression that selects every node it matches.
#[derive(Debug)]
pub struct MatchPattern {
    selection: Expression,
    default_priority: f64,
}

impl MatchPattern {
    /// The pattern as written in the rules.
    ///
    /// # Errors
    /// When one of its alternatives is not a valid XPath 1.0 path.
    pub fn compile(text: &str, compiler: &ExpressionCompiler) -> UblguardResult<Self> {
        let alternatives = TextScanner::over(text).split_top_level('|');
        let default_priority = alternatives
            .iter()
            .map(|alternative| Self::priority_of(alternative))
            .fold(f64::NEG_INFINITY, f64::max);
        let selection = alternatives
            .iter()
            .map(|alternative| Self::as_search(alternative))
            .collect::<Vec<_>>()
            .join(" | ");
        Ok(Self {
            selection: compiler.compile(&selection)?,
            default_priority,
        })
    }

    /// The expression that, evaluated at the document root, selects every node the pattern matches.
    #[must_use]
    pub fn selection(&self) -> &Expression {
        &self.selection
    }

    /// The priority XSLT 1.0 gives the pattern when the template names none.
    #[must_use]
    pub fn default_priority(&self) -> f64 {
        self.default_priority
    }

    fn as_search(alternative: &str) -> String {
        if alternative.starts_with('/') {
            alternative.to_owned()
        } else {
            format!("{}{alternative}", PatternPriorities::DESCENDANT_PREFIX)
        }
    }

    fn priority_of(alternative: &str) -> f64 {
        let compound = alternative.contains('/') || alternative.contains('[');
        if compound {
            PatternPriorities::COMPOUND
        } else if alternative == "*" {
            PatternPriorities::WILDCARD
        } else if alternative.ends_with(":*") {
            PatternPriorities::NAMESPACE_WILDCARD
        } else {
            PatternPriorities::NAME
        }
    }
}
