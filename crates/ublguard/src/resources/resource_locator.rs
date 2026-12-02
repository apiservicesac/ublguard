//! Resolves the paths the rules use, whichever platform they were written for.

use std::path::{Path, PathBuf};

use crate::constants::ResourcePaths;

/// Maps `local:///commons/...`, `../../VALI/commons/...` and plain relative paths to the files of a pack.
#[derive(Clone, Debug)]
pub struct ResourceLocator {
    root: PathBuf,
}

impl ResourceLocator {
    /// A locator for the pack in this directory.
    #[must_use]
    pub fn new(root: PathBuf) -> Self {
        Self { root }
    }

    /// The path of a resource inside the `commons` directory, such as `cpe/catalogo/cat_01.xml`.
    #[must_use]
    pub fn key_of(reference: &str) -> String {
        let without_scheme = reference
            .trim()
            .strip_prefix(ResourcePaths::LOCAL_SCHEME)
            .unwrap_or(reference.trim());
        if let Some(index) = without_scheme.rfind(ResourcePaths::COMMONS_PREFIX) {
            return without_scheme[index + ResourcePaths::COMMONS_PREFIX.len()..].to_owned();
        }
        let mut remaining = without_scheme;
        while let Some(rest) = remaining
            .strip_prefix(ResourcePaths::PARENT_PREFIX)
            .or_else(|| remaining.strip_prefix(ResourcePaths::CURRENT_PREFIX))
        {
            remaining = rest;
        }
        remaining.to_owned()
    }

    /// The `commons` directories of the pack: the tax authority's first, then the reconstructed one.
    #[must_use]
    pub fn commons_directories(&self) -> [PathBuf; 2] {
        [
            self.root.join(ResourcePaths::COMMONS),
            self.root
                .join(ResourcePaths::RECONSTRUCTED)
                .join(ResourcePaths::COMMONS),
        ]
    }

    /// A file of the pack named by its path from the pack's root.
    #[must_use]
    pub fn in_pack(&self, relative: &str) -> PathBuf {
        self.root.join(relative)
    }

    /// The file an `xsl:include` in `including` points to.
    #[must_use]
    pub fn included(&self, including: &Path, reference: &str) -> PathBuf {
        if !reference.starts_with(ResourcePaths::LOCAL_SCHEME) {
            let relative = including.parent().map_or_else(
                || PathBuf::from(reference),
                |directory| directory.join(reference),
            );
            if relative.is_file() {
                return relative;
            }
        }
        let resource_key = Self::key_of(reference);
        self.commons_directories()
            .into_iter()
            .map(|directory| directory.join(&resource_key))
            .find(|candidate| candidate.is_file())
            .unwrap_or_else(|| self.root.join(ResourcePaths::COMMONS).join(resource_key))
    }
}
