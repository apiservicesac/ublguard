//! A call the engine resolves before XPath sees the expression.

use super::compiled_expression::Expression;

/// Which call it is.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum DeferredFunction {
    /// `document(...)`: opens a catalog of the rule pack.
    Document,
    /// `dyn:evaluate(...)`: compiles and runs an expression built as text.
    DynamicEvaluation,
}

/// A call replaced in the expression by a variable, and the argument to compute it from.
#[derive(Debug)]
pub struct DeferredCall {
    /// Which call it was.
    pub function: DeferredFunction,
    /// Its argument, evaluated where the expression is.
    pub argument: Expression,
    /// Name of the variable that took its place.
    pub variable: String,
}
