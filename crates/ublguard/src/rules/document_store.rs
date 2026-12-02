//! The XML files of a pack the rules open with `document()`.

use std::collections::HashMap;
use std::fs;
use std::path::Path;

use sxd_document::Package;
use sxd_xpath::nodeset::Node;

use crate::constants::RulePackLayout;
use crate::error::{UblguardError, UblguardResult};
use crate::input::XmlSource;

/// Every XML file under the `commons` directories, keyed by its path inside them.
#[derive(Default)]
pub struct DocumentStore {
    documents: HashMap<String, Package>,
}

impl DocumentStore {
    /// The XML files of these directories; a file of an earlier one wins over the same path in a later one.
    ///
    /// # Errors
    /// When a file cannot be read or is not well-formed.
    pub fn load(directories: &[impl AsRef<Path>]) -> UblguardResult<Self> {
        let mut store = Self::default();
        for directory in directories {
            let directory = directory.as_ref();
            if directory.is_dir() {
                store.load_directory(directory, directory)?;
            }
        }
        Ok(store)
    }

    /// The root node of the file at this path inside `commons`.
    #[must_use]
    pub fn root(&self, resource_key: &str) -> Option<Node<'_>> {
        self.documents
            .get(resource_key)
            .map(|package| Node::Root(package.as_document().root()))
    }

    fn load_directory(&mut self, base: &Path, directory: &Path) -> UblguardResult<()> {
        let unreadable = |source| UblguardError::Unreadable {
            path: directory.to_path_buf(),
            source,
        };
        for entry in fs::read_dir(directory).map_err(unreadable)? {
            let path = entry.map_err(unreadable)?.path();
            if path.is_dir() {
                self.load_directory(base, &path)?;
                continue;
            }
            let is_xml = path
                .extension()
                .is_some_and(|extension| extension == RulePackLayout::CATALOG_EXTENSION);
            let Ok(relative) = path.strip_prefix(base) else {
                continue;
            };
            let resource_key = relative
                .components()
                .map(|part| part.as_os_str().to_string_lossy())
                .collect::<Vec<_>>()
                .join("/");
            if is_xml && !self.documents.contains_key(&resource_key) {
                self.documents
                    .insert(resource_key, XmlSource::from_file(&path)?.parse()?);
            }
        }
        Ok(())
    }
}
