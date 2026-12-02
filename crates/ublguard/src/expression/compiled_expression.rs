//! An XPath expression of the rules, compiled once.

use std::fmt;

use sxd_xpath::nodeset::Node;
use sxd_xpath::{Context, Value, XPath};

use super::deferred_call::DeferredCall;
use crate::error::{UblguardError, UblguardResult};

/// An XPath 1.0 expression as written in the rules, and its compiled form.
pub struct Expression {
    text: String,
    compiled: XPath,
    deferred_calls: Vec<DeferredCall>,
    variables: Vec<String>,
}

impl Expression {
    /// An expression already compiled, with the calls to resolve before running it.
    #[must_use]
    pub fn compiled(
        text: String,
        compiled: XPath,
        deferred_calls: Vec<DeferredCall>,
        variables: Vec<String>,
    ) -> Self {
        Self {
            text,
            compiled,
            deferred_calls,
            variables,
        }
    }

    /// The variables it refers to, deferred calls included.
    #[must_use]
    pub fn variables(&self) -> &[String] {
        &self.variables
    }

    /// The expression as written in the rules.
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }

    /// The calls whose values must be bound as variables before evaluating it.
    #[must_use]
    pub fn deferred_calls(&self) -> &[DeferredCall] {
        &self.deferred_calls
    }

    /// Its value for a node, with the variables and functions of the context.
    ///
    /// # Errors
    /// When the evaluation fails, such as for a variable that is not bound.
    pub fn evaluate<'document>(
        &self,
        context: &Context<'document>,
        node: Node<'document>,
    ) -> UblguardResult<Value<'document>> {
        self.compiled
            .evaluate(context, node)
            .map_err(|error| UblguardError::Expression {
                expression: self.text.clone(),
                reason: error.to_string(),
            })
    }
}

impl fmt::Debug for Expression {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_tuple("Expression")
            .field(&self.text)
            .finish()
    }
}
