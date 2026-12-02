//! Everything a validation found about one document.

use serde::Serialize;

use super::finding::Finding;
use super::severity::Severity;

/// The findings of one document, in the order the rules raised them.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
pub struct ValidationReport {
    /// Kind of document the rules were chosen for.
    pub document_kind: String,
    /// Version of the rule pack that judged it.
    pub rules_version: String,
    /// What the rules found.
    pub findings: Vec<Finding>,
}

impl ValidationReport {
    /// Whether the tax authority would accept the document.
    #[must_use]
    pub fn accepted(&self) -> bool {
        !self
            .findings
            .iter()
            .any(|finding| finding.severity == Severity::Rejection)
    }

    /// The findings that reject the document.
    pub fn rejections(&self) -> impl Iterator<Item = &Finding> {
        self.findings
            .iter()
            .filter(|finding| finding.severity == Severity::Rejection)
    }

    /// The findings the document is accepted with.
    pub fn observations(&self) -> impl Iterator<Item = &Finding> {
        self.findings
            .iter()
            .filter(|finding| finding.severity == Severity::Observation)
    }
}
