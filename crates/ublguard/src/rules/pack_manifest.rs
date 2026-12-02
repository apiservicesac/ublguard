//! The `pack.toml` of a rule pack.

use std::collections::BTreeMap;

use serde::Deserialize;

use super::document_rule::DocumentRule;

/// Where the descriptions of the error codes are.
#[derive(Clone, Debug, Deserialize)]
pub struct ErrorCatalogManifest {
    /// File, from the `commons` directory.
    pub file: String,
    /// Local name of each entry.
    pub entry: String,
    /// Attribute of the entry holding the code.
    pub code_attribute: String,
}

/// Everything a pack declares about itself.
#[derive(Clone, Debug, Deserialize)]
pub struct PackManifest {
    /// Tax authority whose rules these are.
    pub authority: String,
    /// Version of the rules.
    pub version: String,
    /// Where the files came from.
    pub source: String,
    /// Offset of the tax authority's time zone, such as `-05:00`.
    pub utc_offset: String,
    /// Stylesheets added to every validation, from the pack's root.
    #[serde(default)]
    pub supplements: Vec<String>,
    /// Descriptions of the error codes.
    pub error_catalog: ErrorCatalogManifest,
    /// Prefixes the `file_name` expressions use.
    #[serde(default)]
    pub namespaces: BTreeMap<String, String>,
    /// The kinds of document the pack validates.
    pub documents: Vec<DocumentRule>,
}
