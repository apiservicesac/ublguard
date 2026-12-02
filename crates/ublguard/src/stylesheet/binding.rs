//! A name bound to a value: variables, parameters and arguments.

use super::instruction::Instruction;
use crate::expression::Expression;

/// Where the value of a binding comes from.
#[derive(Debug)]
pub enum ValueSource {
    /// The `select` expression.
    Expression(Expression),
    /// The content, whose text becomes a result tree fragment.
    Body(Vec<Instruction>),
    /// Neither: the empty string.
    Empty,
}

/// A variable, a parameter or an argument.
#[derive(Debug)]
pub struct Binding {
    /// Its name.
    pub name: String,
    /// Where its value comes from.
    pub value: ValueSource,
}

/// A binding at the top of a stylesheet.
#[derive(Debug)]
pub struct GlobalBinding {
    /// The binding.
    pub binding: Binding,
    /// Whether the caller may give its value, as for `xsl:param`.
    pub external: bool,
}
