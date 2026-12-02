//! `format-number`: a number with a fixed count of decimals.

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

/// Formats a number after a pattern such as `#####0.00`, without grouping.
pub struct FormatNumber;

impl Function for FormatNumber {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        arguments.exactly(2)?;
        let pattern = arguments.pop_string()?;
        let number = arguments.pop_number()?;
        if pattern.contains(',') {
            return Err(Error::Other(format!(
                "grouping in format-number pattern {pattern:?} is not supported"
            )));
        }
        if number.is_nan() {
            return Ok(Value::String("NaN".to_owned()));
        }
        let (integer_pattern, fraction_pattern) = pattern.split_once('.').unwrap_or((&pattern, ""));
        let decimals = fraction_pattern
            .chars()
            .filter(|character| matches!(character, '0' | '#'))
            .count();
        let minimum_integer_digits = integer_pattern
            .chars()
            .filter(|character| *character == '0')
            .count();
        let formatted = format!("{number:.decimals$}");
        let (sign, digits) = formatted
            .strip_prefix('-')
            .map_or(("", formatted.as_str()), |rest| ("-", rest));
        let integer_length = digits.find('.').unwrap_or(digits.len());
        let padding = "0".repeat(minimum_integer_digits.saturating_sub(integer_length));
        let trimmed = if minimum_integer_digits == 0 && digits.starts_with("0.") {
            &digits[1..]
        } else {
            digits
        };
        Ok(Value::String(format!("{sign}{padding}{trimmed}")))
    }
}
