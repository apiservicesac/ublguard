//! XML text, from a file or from memory, ready to be parsed.

use std::fs;
use std::path::Path;

use sxd_document::Package;

use crate::constants::RulePackLayout;
use crate::error::{UblguardError, UblguardResult};

/// XML text and where it came from, so a parse error can name it.
pub struct XmlSource {
    origin: String,
    text: String,
}

impl XmlSource {
    /// Text read from a file.
    ///
    /// # Errors
    /// When the file cannot be read.
    pub fn from_file(path: &Path) -> UblguardResult<Self> {
        let text = fs::read_to_string(path).map_err(|source| UblguardError::Unreadable {
            path: path.to_path_buf(),
            source,
        })?;
        Ok(Self::from_text(path.display().to_string(), text))
    }

    /// Text already in memory.
    #[must_use]
    pub fn from_text(origin: String, text: String) -> Self {
        let text = text
            .strip_prefix(RulePackLayout::BYTE_ORDER_MARK)
            .map(str::to_owned)
            .unwrap_or(text);
        Self { origin, text }
    }

    /// The parsed document.
    ///
    /// # Errors
    /// When the text is not well-formed XML.
    pub fn parse(&self) -> UblguardResult<Package> {
        sxd_document::parser::parse(&self.text).map_err(|error| UblguardError::MalformedXml {
            origin: self.origin.clone(),
            reason: format!("{error:?}"),
        })
    }
}
