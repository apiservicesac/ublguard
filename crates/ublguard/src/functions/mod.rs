//! Functions the rules call that XPath 1.0 lacks.

mod calendar_clock;
mod calendar_duration;
mod calendar_instant;
mod datapower_variable;
mod date_difference;
mod date_seconds;
mod extension_functions;
mod focus_measure;
mod format_number;
mod key_lookup;
mod lookaround_repetition;
mod pattern_cache;
mod regular_expression_match;
mod today;

pub use calendar_clock::CalendarClock;
pub use extension_functions::ExtensionFunctions;
