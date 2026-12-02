//! One step of a template.

use super::binding::Binding;
use super::conditional::{Choice, ConditionalBody};
use crate::expression::Expression;

/// What the engine does at one step of a template.
#[derive(Debug)]
pub enum Instruction {
    /// Writes fixed text.
    Text(String),
    /// Writes the string value of an expression.
    ValueOf(Expression),
    /// Writes the string value of an expression, standing for a copy of its nodes.
    CopyOf(Expression),
    /// Binds a variable for the instructions after it.
    Variable(Binding),
    /// Runs its body when the condition holds.
    Condition(ConditionalBody),
    /// Runs the first branch whose condition holds.
    Choice(Choice),
    /// Runs its body once for each selected node.
    ForEach {
        /// The nodes.
        select: Expression,
        /// What runs for each.
        body: Vec<Instruction>,
    },
    /// Runs a named template.
    CallTemplate {
        /// Its name.
        name: String,
        /// The values of its parameters.
        arguments: Vec<Binding>,
    },
    /// Runs the best template for each selected node.
    ApplyTemplates {
        /// The nodes, or the children when absent.
        select: Option<Expression>,
        /// The mode the templates must have.
        mode: Option<String>,
        /// The values of their parameters.
        arguments: Vec<Binding>,
    },
    /// Reports a message, ending the run when `terminate` is set.
    Message {
        /// Whether it ends the run.
        terminate: bool,
        /// What builds the message.
        body: Vec<Instruction>,
    },
    /// Output markup, whose content still runs for its text.
    Container(Vec<Instruction>),
    /// An extension instruction of the original platform that does nothing here.
    Ignored,
}
