//! Which stylesheet validates one kind of document.

use serde::Deserialize;

/// One kind of document of a pack, recognised by its root element and type code.
#[derive(Clone, Debug, Deserialize)]
pub struct DocumentRule {
    /// Name of the kind, such as `invoice`.
    pub kind: String,
    /// Local name of its root element.
    pub root: String,
    /// Its type code, when the root element alone does not tell the kind.
    pub type_code: Option<String>,
    /// Stylesheet validating it, from the pack's root.
    pub stylesheet: String,
    /// XPath building the name of the file sent to the tax authority, evaluated at the root element.
    pub file_name: String,
}

impl DocumentRule {
    /// Whether a document with this root element and type code is of this kind.
    #[must_use]
    pub fn applies_to(&self, root: &str, type_code: Option<&str>) -> bool {
        self.root == root
            && self
                .type_code
                .as_deref()
                .is_none_or(|wanted| Some(wanted) == type_code)
    }
}
