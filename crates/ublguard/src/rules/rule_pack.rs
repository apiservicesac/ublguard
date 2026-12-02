//! A rule pack opened from disk.

use std::cell::OnceCell;
use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};

use chrono::FixedOffset;
use sxd_document::dom::{ChildOfElement, Element};

use super::document_rule::DocumentRule;
use super::document_store::DocumentStore;
use super::error_catalog::ErrorCatalog;
use super::pack_manifest::PackManifest;
use crate::constants::RulePackLayout;
use crate::error::{UblguardError, UblguardResult};
use crate::expression::ExpressionCompiler;
use crate::resources::ResourceLocator;
use crate::stylesheet::{Stylesheet, StylesheetReader};

/// The stylesheets, catalogs and error descriptions of one version of a tax authority's rules.
pub struct RulePack {
    directory: PathBuf,
    manifest: PackManifest,
    locator: ResourceLocator,
    documents: DocumentStore,
    errors: ErrorCatalog,
    utc_offset: FixedOffset,
    stylesheets: HashMap<String, OnceCell<Stylesheet>>,
}

impl RulePack {
    /// The pack in this directory.
    ///
    /// # Errors
    /// When its manifest is missing or wrong, or one of its catalogs is not well-formed.
    pub fn open(directory: &Path) -> UblguardResult<Self> {
        let manifest_path = directory.join(RulePackLayout::MANIFEST);
        let text =
            fs::read_to_string(&manifest_path).map_err(|source| UblguardError::Unreadable {
                path: manifest_path.clone(),
                source,
            })?;
        let invalid = |reason: String| UblguardError::InvalidRulePack {
            path: directory.to_path_buf(),
            reason,
        };
        let manifest: PackManifest =
            toml::from_str(&text).map_err(|error| invalid(error.to_string()))?;
        let utc_offset = manifest
            .utc_offset
            .parse::<FixedOffset>()
            .map_err(|error| invalid(format!("utc_offset {:?}: {error}", manifest.utc_offset)))?;
        let locator = ResourceLocator::new(directory.to_path_buf());
        let documents = DocumentStore::load(&locator.commons_directories())?;
        let errors = ErrorCatalog::read(&documents, &manifest.error_catalog);
        let stylesheets = manifest
            .documents
            .iter()
            .map(|rule| (rule.stylesheet.clone(), OnceCell::new()))
            .collect();
        Ok(Self {
            directory: directory.to_path_buf(),
            manifest,
            locator,
            documents,
            errors,
            utc_offset,
            stylesheets,
        })
    }

    /// What the pack declares about itself.
    #[must_use]
    pub fn manifest(&self) -> &PackManifest {
        &self.manifest
    }

    /// The XML files the rules open.
    #[must_use]
    pub fn documents(&self) -> &DocumentStore {
        &self.documents
    }

    /// The descriptions of the error codes.
    #[must_use]
    pub fn errors(&self) -> &ErrorCatalog {
        &self.errors
    }

    /// Offset of the tax authority's time zone.
    #[must_use]
    pub fn utc_offset(&self) -> FixedOffset {
        self.utc_offset
    }

    /// The rule for a document with this root element.
    ///
    /// # Errors
    /// When the pack validates no such document.
    pub fn rule_for(&self, root: Element<'_>) -> UblguardResult<&DocumentRule> {
        let root_name = root.name().local_part();
        let type_code_name = format!("{root_name}{}", RulePackLayout::TYPE_CODE_SUFFIX);
        let type_code = root
            .children()
            .into_iter()
            .filter_map(ChildOfElement::element)
            .find(|child| child.name().local_part() == type_code_name)
            .map(|child| {
                child
                    .children()
                    .into_iter()
                    .filter_map(ChildOfElement::text)
                    .map(|text| text.text())
                    .collect::<String>()
            })
            .map(|text| text.trim().to_owned());
        self.manifest
            .documents
            .iter()
            .find(|rule| rule.applies_to(root_name, type_code.as_deref()))
            .ok_or_else(|| UblguardError::UnknownDocument {
                root: root_name.to_owned(),
                type_code,
            })
    }

    /// The compiled stylesheet of a rule, read on first use.
    ///
    /// # Errors
    /// When the stylesheet or one of its includes cannot be read or run.
    pub fn stylesheet(&self, rule: &DocumentRule) -> UblguardResult<&Stylesheet> {
        let cell = self.stylesheets.get(&rule.stylesheet).ok_or_else(|| {
            UblguardError::InvalidRulePack {
                path: self.directory.clone(),
                reason: format!("no stylesheet {:?}", rule.stylesheet),
            }
        })?;
        if let Some(stylesheet) = cell.get() {
            return Ok(stylesheet);
        }
        let compiler = ExpressionCompiler::xpath();
        let supplements: Vec<PathBuf> = self
            .manifest
            .supplements
            .iter()
            .map(|path| self.locator.in_pack(path))
            .collect();
        let stylesheet = StylesheetReader::new(&compiler, &self.locator)
            .read(&self.locator.in_pack(&rule.stylesheet), &supplements)?;
        Ok(cell.get_or_init(|| stylesheet))
    }
}
