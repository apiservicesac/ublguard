//! `position()` and `last()` of the node being iterated.

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

/// A number the engine knows about the iteration: the position of the node, or the size.
pub struct FocusMeasure {
    value: u32,
}

impl FocusMeasure {
    /// The function, answering this number.
    #[must_use]
    pub fn new(value: usize) -> Self {
        Self {
            value: u32::try_from(value).unwrap_or(u32::MAX),
        }
    }
}

impl Function for FocusMeasure {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        Args(arguments).exactly(0)?;
        Ok(Value::Number(f64::from(self.value)))
    }
}
