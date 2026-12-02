//! One rule a document breaks.

use serde::Serialize;

use super::severity::Severity;

/// A rule the document breaks, with the tax authority's own code.
#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
pub struct Finding {
    /// The tax authority's code for the rule.
    pub code: String,
    /// Whether it rejects the document or only observes it.
    pub severity: Severity,
    /// The message the rules build, naming the node and its value.
    pub message: String,
    /// The tax authority's description of the code, when its catalog has one.
    pub description: Option<String>,
}

impl Finding {
    /// A finding that rejects the document.
    #[must_use]
    pub fn rejection(code: String, message: String) -> Self {
        Self {
            code,
            severity: Severity::Rejection,
            message,
            description: None,
        }
    }

    /// A finding the document is accepted with.
    #[must_use]
    pub fn observation(code: String, message: String) -> Self {
        Self {
            code,
            severity: Severity::Observation,
            message,
            description: None,
        }
    }

    /// The same finding, described with the tax authority's catalog.
    #[must_use]
    pub fn described(self, description: Option<String>) -> Self {
        Self {
            description,
            ..self
        }
    }
}
