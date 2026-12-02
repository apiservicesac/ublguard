//! A span of time of the rules, as seconds.

use std::fmt::Write;

use crate::constants::CalendarUnits;

/// An XML Schema duration made of days, hours, minutes and seconds.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct CalendarDuration {
    seconds: i64,
}

impl CalendarDuration {
    /// A duration of this many seconds.
    #[must_use]
    pub fn of_seconds(seconds: i64) -> Self {
        Self { seconds }
    }

    /// The duration, or `None` when the text is not one or counts years or months.
    #[must_use]
    pub fn parse(text: &str) -> Option<Self> {
        let text = text.trim();
        let (sign, unsigned) = text.strip_prefix('-').map_or((1, text), |rest| (-1, rest));
        let body = unsigned.strip_prefix('P')?;
        let (date_part, time_part) = body.split_once('T').unwrap_or((body, ""));
        let mut seconds = 0_i64;
        for (amount, unit) in Self::components(date_part)? {
            seconds += match unit {
                'D' => amount * CalendarUnits::SECONDS_PER_DAY,
                _ => return None,
            };
        }
        for (amount, unit) in Self::components(time_part)? {
            seconds += match unit {
                'H' => amount * CalendarUnits::SECONDS_PER_HOUR,
                'M' => amount * CalendarUnits::SECONDS_PER_MINUTE,
                'S' => amount,
                _ => return None,
            };
        }
        Some(Self {
            seconds: sign * seconds,
        })
    }

    /// Its length in seconds.
    #[must_use]
    pub fn seconds(self) -> i64 {
        self.seconds
    }

    /// The XML Schema spelling, such as `-P3DT4H`.
    #[must_use]
    pub fn text(self) -> String {
        let sign = if self.seconds < 0 { "-" } else { "" };
        let mut remaining = self.seconds.abs();
        let days = remaining / CalendarUnits::SECONDS_PER_DAY;
        remaining %= CalendarUnits::SECONDS_PER_DAY;
        let hours = remaining / CalendarUnits::SECONDS_PER_HOUR;
        remaining %= CalendarUnits::SECONDS_PER_HOUR;
        let minutes = remaining / CalendarUnits::SECONDS_PER_MINUTE;
        remaining %= CalendarUnits::SECONDS_PER_MINUTE;
        let has_time = hours > 0 || minutes > 0 || remaining > 0;
        let mut text = format!("{sign}P");
        if days > 0 {
            let _ = write!(text, "{days}D");
        }
        if has_time || days == 0 {
            text.push('T');
        }
        if hours > 0 {
            let _ = write!(text, "{hours}H");
        }
        if minutes > 0 {
            let _ = write!(text, "{minutes}M");
        }
        if remaining > 0 || (!has_time && days == 0) {
            let _ = write!(text, "{remaining}S");
        }
        text
    }

    fn components(text: &str) -> Option<Vec<(i64, char)>> {
        let mut components = Vec::new();
        let mut amount = String::new();
        for character in text.chars() {
            if character.is_ascii_digit() || character == '.' {
                amount.push(character);
            } else {
                let whole = amount.split('.').next().unwrap_or_default();
                components.push((whole.parse::<i64>().ok()?, character));
                amount.clear();
            }
        }
        amount.is_empty().then_some(components)
    }
}
