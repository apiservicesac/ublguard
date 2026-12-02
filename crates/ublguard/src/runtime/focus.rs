//! The node the rules are looking at.

use sxd_xpath::nodeset::Node;

/// The context node, with its position and the size of the iteration it belongs to.
#[derive(Clone, Copy, Debug)]
pub struct Focus<'document> {
    /// The node.
    pub node: Node<'document>,
    /// Its position, from one.
    pub position: usize,
    /// How many nodes the iteration has.
    pub size: usize,
}

impl<'document> Focus<'document> {
    /// A node on its own.
    #[must_use]
    pub fn single(node: Node<'document>) -> Self {
        Self {
            node,
            position: 1,
            size: 1,
        }
    }

    /// The root of the document the node belongs to.
    #[must_use]
    pub fn document_root(&self) -> Self {
        Self::single(Node::Root(self.node.document().root()))
    }
}
