//! An `xsl:key`.

use crate::expression::{Expression, MatchPattern};

/// An index of nodes by a value, which `key()` looks up.
#[derive(Debug)]
pub struct KeyDefinition {
    /// Name `key()` uses.
    pub name: String,
    /// Nodes indexed.
    pub pattern: MatchPattern,
    /// Value each node is indexed by.
    pub usage: Expression,
}
