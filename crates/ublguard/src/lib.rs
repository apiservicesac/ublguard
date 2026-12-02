//! Validates UBL electronic invoices offline against the official rules of each tax authority.
//!
//! The rules run as the tax authority publishes them: ublguard executes its XSLT stylesheets
//! with its own engine, so a new version of the rules is a new rule pack, not new code.

pub mod constants;
pub mod error;
pub mod input;
pub mod report;
pub mod rules;
pub mod validation_options;
pub mod validator;

mod expression;
mod functions;
mod resources;
mod runtime;
mod stylesheet;

pub use error::{UblguardError, UblguardResult};
pub use input::XmlSource;
pub use report::{Finding, Severity, ValidationReport};
pub use validation_options::{ReportingMode, ValidationOptions};
pub use validator::Validator;
