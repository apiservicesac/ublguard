//! A date or a date and time of the rules, as seconds since 1970 in UTC.

use chrono::{NaiveDate, NaiveDateTime, NaiveTime};

use crate::constants::CalendarUnits;

/// A moment read from an XML Schema date or date and time.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct CalendarInstant {
    seconds: i64,
}

impl CalendarInstant {
    /// The moment, or `None` when the text is neither a date nor a date and time.
    #[must_use]
    pub fn parse(text: &str) -> Option<Self> {
        let text = text.trim();
        let date = NaiveDate::parse_from_str(
            text.get(..CalendarUnits::DATE_LENGTH)?,
            CalendarUnits::DATE_LAYOUT,
        )
        .ok()?;
        let rest = text.get(CalendarUnits::DATE_LENGTH..)?;
        let (time, zone) = match rest.strip_prefix('T') {
            Some(after) => {
                let zone_start = after.find(['Z', '+', '-']).unwrap_or(after.len());
                (Some(&after[..zone_start]), &after[zone_start..])
            }
            None => (None, rest),
        };
        let time = match time {
            Some(time_text) => {
                let full = format!("{}T{time_text}", date.format(CalendarUnits::DATE_LAYOUT));
                NaiveDateTime::parse_from_str(&full, CalendarUnits::DATE_TIME_LAYOUT)
                    .ok()?
                    .time()
            }
            None => NaiveTime::MIN,
        };
        let offset = Self::offset_seconds(zone)?;
        Some(Self {
            seconds: date.and_time(time).and_utc().timestamp() - offset,
        })
    }

    /// Seconds since 1970-01-01T00:00:00Z.
    #[must_use]
    pub fn seconds(self) -> i64 {
        self.seconds
    }

    fn offset_seconds(zone: &str) -> Option<i64> {
        if zone.is_empty() || zone == CalendarUnits::UTC_DESIGNATOR {
            return Some(0);
        }
        let sign = match zone.chars().next()? {
            '+' => 1,
            '-' => -1,
            _ => return None,
        };
        let (hours, minutes) = zone.get(1..)?.split_once(':')?;
        let hours: i64 = hours.parse().ok()?;
        let minutes: i64 = minutes.parse().ok()?;
        Some(
            sign * (hours * CalendarUnits::SECONDS_PER_HOUR
                + minutes * CalendarUnits::SECONDS_PER_MINUTE),
        )
    }
}
