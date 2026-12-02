//! How a validation should behave.

use chrono::NaiveDate;

/// Whether to stop where the tax authority stops.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum ReportingMode {
    /// Stops at the first rejection, as the tax authority does.
    #[default]
    FirstRejection,
    /// Goes on after each rejection, to show everything at once.
    Exhaustive,
}

/// Choices of one validation.
#[derive(Clone, Debug, Default)]
pub struct ValidationOptions {
    /// Where to stop.
    pub mode: ReportingMode,
    /// Name of the file as sent to the tax authority; built from the document when absent.
    pub file_name: Option<String>,
    /// Day of the validation; today in the tax authority's time zone when absent.
    pub today: Option<NaiveDate>,
}
