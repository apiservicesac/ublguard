//! Turns calls to the reporting templates into findings.

use sxd_xpath::Value;

use crate::constants::{ReportingParameters, ReportingTemplates};
use crate::report::Finding;

/// Recognises `rejectCall` and `addWarning` and reads the code and message they were given.
pub struct ReportingHook;

impl ReportingHook {
    /// Whether the engine handles this template itself.
    #[must_use]
    pub fn handles(name: &str) -> bool {
        name == ReportingTemplates::REJECTION || name == ReportingTemplates::OBSERVATION
    }

    /// The finding a call to this template reports, given its arguments.
    #[must_use]
    pub fn finding(name: &str, arguments: &[(String, Value<'_>)]) -> Option<Finding> {
        let argument = |wanted: &str| {
            arguments
                .iter()
                .find(|(name, _)| name == wanted)
                .map_or_else(String::new, |(_, value)| value.string())
        };
        match name {
            ReportingTemplates::REJECTION => Some(Finding::rejection(
                argument(ReportingParameters::REJECTION_CODE),
                argument(ReportingParameters::REJECTION_MESSAGE),
            )),
            ReportingTemplates::OBSERVATION => Some(Finding::observation(
                argument(ReportingParameters::OBSERVATION_CODE),
                argument(ReportingParameters::OBSERVATION_MESSAGE),
            )),
            _ => None,
        }
    }
}
