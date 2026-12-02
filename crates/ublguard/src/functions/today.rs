//! `date:date()` and `current-date()`: the day of the validation.

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

use super::calendar_clock::CalendarClock;

/// Today, with the offset of the tax authority.
pub struct Today {
    clock: CalendarClock,
}

impl Today {
    /// The function, reading today from this clock.
    #[must_use]
    pub fn new(clock: CalendarClock) -> Self {
        Self { clock }
    }
}

impl Function for Today {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        if arguments.len() == 1 {
            return Ok(Value::String(arguments.pop_string()?));
        }
        arguments.exactly(0)?;
        Ok(Value::String(self.clock.today_text()))
    }
}
