//! `date:seconds`: seconds of a duration, or since 1970 for a date.

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

use super::calendar_clock::CalendarClock;
use super::calendar_duration::CalendarDuration;
use super::calendar_instant::CalendarInstant;

/// Turns a duration or a moment into seconds, or `NaN` for anything else.
pub struct DateSeconds {
    clock: CalendarClock,
}

impl DateSeconds {
    /// The function, reading today from this clock when called without an argument.
    #[must_use]
    pub fn new(clock: CalendarClock) -> Self {
        Self { clock }
    }
}

impl DateSeconds {
    #[expect(
        clippy::cast_precision_loss,
        reason = "seconds of dates and durations stay far below 2^52"
    )]
    fn as_number(seconds: i64) -> f64 {
        seconds as f64
    }
}

impl Function for DateSeconds {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        arguments.at_most(1)?;
        let text = if arguments.is_empty() {
            self.clock.today_text()
        } else {
            arguments.pop_string()?
        };
        let seconds = CalendarDuration::parse(&text)
            .map(CalendarDuration::seconds)
            .or_else(|| CalendarInstant::parse(&text).map(CalendarInstant::seconds));
        Ok(Value::Number(seconds.map_or(f64::NAN, Self::as_number)))
    }
}
