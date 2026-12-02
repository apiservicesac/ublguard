//! The day the validation runs on, in the tax authority's time zone.

use chrono::{FixedOffset, NaiveDate};

use crate::constants::CalendarUnits;

/// What `date:date()` and `current-date()` answer.
#[derive(Clone, Copy, Debug)]
pub struct CalendarClock {
    today: NaiveDate,
    offset: FixedOffset,
}

impl CalendarClock {
    /// A clock fixed on this day and offset.
    #[must_use]
    pub fn new(today: NaiveDate, offset: FixedOffset) -> Self {
        Self { today, offset }
    }

    /// Today as an XML Schema date with its offset, such as `2026-12-02-05:00`.
    #[must_use]
    pub fn today_text(self) -> String {
        let date = self.today.format(CalendarUnits::DATE_LAYOUT);
        if self.offset.local_minus_utc() == 0 {
            format!("{date}{}", CalendarUnits::UTC_DESIGNATOR)
        } else {
            format!("{date}{}", self.offset)
        }
    }
}
