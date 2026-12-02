//! What a validation tells about a document.

mod finding;
mod severity;
mod validation_report;

pub use finding::Finding;
pub use severity::Severity;
pub use validation_report::ValidationReport;
