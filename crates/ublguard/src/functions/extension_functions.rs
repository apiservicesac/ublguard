//! Registers the functions the rules need on every XPath context.

use std::collections::HashMap;
use std::rc::Rc;
use std::sync::Arc;

use sxd_xpath::Context;

use super::calendar_clock::CalendarClock;
use super::datapower_variable::DataPowerVariable;
use super::date_difference::DateDifference;
use super::date_seconds::DateSeconds;
use super::focus_measure::FocusMeasure;
use super::format_number::FormatNumber;
use super::key_lookup::KeyLookup;
use super::pattern_cache::PatternCache;
use super::regular_expression_match::RegularExpressionMatch;
use super::today::Today;
use crate::constants::{ExtensionFunctionNames, LanguageNamespaces};
use crate::stylesheet::KeyDefinition;

/// The shared state of the extension functions of one run.
pub struct ExtensionFunctions {
    patterns: Rc<PatternCache>,
    clock: CalendarClock,
    platform_variables: Arc<HashMap<String, String>>,
    keys: Arc<[KeyDefinition]>,
    namespaces: Arc<[(String, String)]>,
}

impl ExtensionFunctions {
    /// The functions of one run.
    #[must_use]
    pub fn new(
        clock: CalendarClock,
        platform_variables: Arc<HashMap<String, String>>,
        keys: Arc<[KeyDefinition]>,
        namespaces: Arc<[(String, String)]>,
    ) -> Self {
        Self {
            patterns: Rc::new(PatternCache::default()),
            clock,
            platform_variables,
            keys,
            namespaces,
        }
    }

    /// Adds every function to the context, with the position and size of the current iteration.
    pub fn register(&self, context: &mut Context<'_>, position: usize, size: usize) {
        let regular_expressions = LanguageNamespaces::EXSLT_REGULAR_EXPRESSIONS;
        let dates = LanguageNamespaces::EXSLT_DATES;
        context.set_function(
            (
                regular_expressions,
                ExtensionFunctionNames::REGULAR_EXPRESSION_MATCH,
            ),
            RegularExpressionMatch::new(Rc::clone(&self.patterns)),
        );
        context.set_function(
            ExtensionFunctionNames::MATCHES,
            RegularExpressionMatch::new(Rc::clone(&self.patterns)),
        );
        context.set_function(
            (dates, ExtensionFunctionNames::SECONDS),
            DateSeconds::new(self.clock),
        );
        context.set_function((dates, ExtensionFunctionNames::DIFFERENCE), DateDifference);
        context.set_function(
            (dates, ExtensionFunctionNames::TODAY),
            Today::new(self.clock),
        );
        context.set_function(ExtensionFunctionNames::CURRENT_DATE, Today::new(self.clock));
        context.set_function(
            (
                LanguageNamespaces::DATAPOWER,
                ExtensionFunctionNames::DATAPOWER_VARIABLE,
            ),
            DataPowerVariable::new(Arc::clone(&self.platform_variables)),
        );
        context.set_function(ExtensionFunctionNames::FORMAT_NUMBER, FormatNumber);
        context.set_function(
            ExtensionFunctionNames::KEY_LOOKUP,
            KeyLookup::new(Arc::clone(&self.keys), Arc::clone(&self.namespaces)),
        );
        context.set_function(
            ExtensionFunctionNames::POSITION,
            FocusMeasure::new(position),
        );
        context.set_function(ExtensionFunctionNames::LAST, FocusMeasure::new(size));
    }
}
