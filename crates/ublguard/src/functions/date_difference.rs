//! `date:difference`: the duration from one moment to another.

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

use super::calendar_duration::CalendarDuration;
use super::calendar_instant::CalendarInstant;

/// The duration from the first moment to the second, or the empty string when either is not one.
pub struct DateDifference;

impl Function for DateDifference {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        arguments.exactly(2)?;
        let end_text = arguments.pop_string()?;
        let start_text = arguments.pop_string()?;
        let difference = CalendarInstant::parse(&start_text)
            .zip(CalendarInstant::parse(&end_text))
            .map(|(start, end_moment)| {
                CalendarDuration::of_seconds(end_moment.seconds() - start.seconds()).text()
            });
        Ok(Value::String(difference.unwrap_or_default()))
    }
}
