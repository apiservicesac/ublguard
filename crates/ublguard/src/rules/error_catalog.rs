//! The tax authority's description of each error code.

use std::collections::HashMap;

use sxd_document::dom::{ChildOfElement, ChildOfRoot};
use sxd_xpath::nodeset::Node;

use super::document_store::DocumentStore;
use super::pack_manifest::ErrorCatalogManifest;

/// Descriptions by code.
#[derive(Debug, Default)]
pub struct ErrorCatalog {
    descriptions: HashMap<String, String>,
}

impl ErrorCatalog {
    /// The catalog the manifest points to, empty when the file is missing.
    #[must_use]
    pub fn read(store: &DocumentStore, manifest: &ErrorCatalogManifest) -> Self {
        let mut descriptions = HashMap::new();
        let Some(Node::Root(root)) = store.root(&manifest.file) else {
            return Self { descriptions };
        };
        for top_element in root.children().into_iter().filter_map(ChildOfRoot::element) {
            for entry in top_element
                .children()
                .into_iter()
                .filter_map(ChildOfElement::element)
            {
                if entry.name().local_part() != manifest.entry {
                    continue;
                }
                if let Some(code) = entry.attribute_value(manifest.code_attribute.as_str()) {
                    let text: String = entry
                        .children()
                        .into_iter()
                        .filter_map(ChildOfElement::text)
                        .map(|text| text.text())
                        .collect();
                    descriptions.insert(code.to_owned(), text.trim().to_owned());
                }
            }
        }
        Self { descriptions }
    }

    /// The description of a code.
    #[must_use]
    pub fn describe(&self, code: &str) -> Option<String> {
        self.descriptions.get(code).cloned()
    }
}
