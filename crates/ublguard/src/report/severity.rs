//! How serious a finding is.

use serde::Serialize;

/// Whether the tax authority would reject the document or only observe it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Severity {
    /// The tax authority rejects the document.
    Rejection,
    /// The tax authority accepts the document with an observation.
    Observation,
}
