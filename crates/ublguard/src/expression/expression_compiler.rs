//! Turns the text of an XPath expression into a compiled expression.

use sxd_xpath::Factory;

use super::call_spacing::CallSpacing;
use super::compiled_expression::Expression;
use super::deferred_call::DeferredCall;
use super::deferred_call_extractor::DeferredCallExtractor;
use super::text_scanner::TextScanner;
use crate::error::{UblguardError, UblguardResult};

/// Compiles XPath 1.0 expressions, taking out the calls the engine resolves itself.
pub struct ExpressionCompiler {
    factory: Factory,
}

impl ExpressionCompiler {
    /// A compiler for XPath 1.0.
    #[must_use]
    pub fn xpath() -> Self {
        Self {
            factory: Factory::new(),
        }
    }

    /// The compiled expression.
    ///
    /// # Errors
    /// When the text is not a valid XPath 1.0 expression.
    pub fn compile(&self, text: &str) -> UblguardResult<Expression> {
        let (rewritten, extracted) = DeferredCallExtractor::extract(&CallSpacing::tightened(text));
        let variables = TextScanner::over(&rewritten).variable_references();
        let mut deferred_calls = Vec::with_capacity(extracted.len());
        for call in extracted {
            let argument = self.compile(&call.argument)?;
            deferred_calls.push(DeferredCall {
                function: call.function,
                argument,
                variable: call.variable,
            });
        }
        let failure = |reason: String| UblguardError::Expression {
            expression: text.to_owned(),
            reason,
        };
        match self.factory.build(&rewritten) {
            Ok(Some(compiled)) => Ok(Expression::compiled(
                text.to_owned(),
                compiled,
                deferred_calls,
                variables,
            )),
            Ok(None) => Err(failure("the expression is empty".to_owned())),
            Err(error) => Err(failure(error.to_string())),
        }
    }
}
