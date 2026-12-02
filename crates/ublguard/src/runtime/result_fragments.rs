//! Result tree fragments: the value of a variable built from its content.

use sxd_document::dom::Document;
use sxd_xpath::Value;
use sxd_xpath::nodeset::{Node, Nodeset};

use crate::constants::XPathFragments;

/// Builds result tree fragments on a scratch document, so they behave as in XSLT 1.0.
pub struct ResultFragments<'document> {
    scratch: Document<'document>,
}

impl<'document> ResultFragments<'document> {
    /// Fragments built on this scratch document.
    #[must_use]
    pub fn built_on(scratch: Document<'document>) -> Self {
        Self { scratch }
    }

    /// A fragment holding this text: its string value is the text and it is always true.
    #[must_use]
    pub fn fragment(&self, text: &str) -> Value<'document> {
        let element = self
            .scratch
            .create_element(XPathFragments::FRAGMENT_ELEMENT);
        element.append_child(self.scratch.create_text(text));
        let mut nodes = Nodeset::new();
        nodes.add(Node::Element(element));
        Value::Nodeset(nodes)
    }
}
