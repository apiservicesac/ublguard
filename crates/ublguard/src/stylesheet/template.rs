//! An `xsl:template`.

use super::binding::Binding;
use super::instruction::Instruction;
use crate::expression::MatchPattern;

/// A template, reached by its name, by its pattern, or both.
#[derive(Debug)]
pub struct Template {
    /// Name `xsl:call-template` uses.
    pub name: Option<String>,
    /// Nodes `xsl:apply-templates` uses it for.
    pub pattern: Option<MatchPattern>,
    /// Mode it belongs to.
    pub mode: Option<String>,
    /// Priority against other templates matching the same node.
    pub priority: f64,
    /// Its parameters, with their default values.
    pub parameters: Vec<Binding>,
    /// What it runs.
    pub body: Vec<Instruction>,
}
