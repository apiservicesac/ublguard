//! `dp:variable`: values the platform hands to the rules.

use std::collections::HashMap;
use std::sync::Arc;

use sxd_xpath::Value;
use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};

/// The value of a DataPower variable, or the empty string when it has none.
pub struct DataPowerVariable {
    values: Arc<HashMap<String, String>>,
}

impl DataPowerVariable {
    /// The function, answering from these values.
    #[must_use]
    pub fn new(values: Arc<HashMap<String, String>>) -> Self {
        Self { values }
    }
}

impl Function for DataPowerVariable {
    fn evaluate<'document>(
        &self,
        _context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        arguments.exactly(1)?;
        let name = arguments.pop_string()?;
        Ok(Value::String(
            self.values.get(&name).cloned().unwrap_or_default(),
        ))
    }
}
