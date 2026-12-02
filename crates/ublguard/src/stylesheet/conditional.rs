//! Instructions run only when a condition holds.

use super::instruction::Instruction;
use crate::expression::Expression;

/// A condition and what runs when it holds.
#[derive(Debug)]
pub struct ConditionalBody {
    /// The condition.
    pub test: Expression,
    /// What runs when it holds.
    pub body: Vec<Instruction>,
}

/// An `xsl:choose`: the first branch whose condition holds, or the fallback.
#[derive(Debug)]
pub struct Choice {
    /// The `xsl:when` branches, in order.
    pub branches: Vec<ConditionalBody>,
    /// The `xsl:otherwise` content.
    pub fallback: Vec<Instruction>,
}
