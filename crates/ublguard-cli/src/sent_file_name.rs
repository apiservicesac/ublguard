//! The name a document had when sent to the tax authority, read from its file.

use std::path::Path;

/// Recognises file names such as `20123456789-01-F001-123.xml`, which the rules check against the content.
pub struct SentFileName;

impl SentFileName {
    /// Length of a taxpayer number.
    const TAXPAYER_NUMBER_LENGTH: usize = 11;
    /// Parts of the name: taxpayer, type, series and number.
    const MINIMUM_PARTS: usize = 4;

    /// The file's name, when it has the shape of a name sent to the tax authority.
    #[must_use]
    pub fn from_path(path: &Path) -> Option<String> {
        let name = path.file_name()?.to_str()?;
        let stem = name
            .strip_suffix(".xml")
            .or_else(|| name.strip_suffix(".XML"))?;
        let parts: Vec<&str> = stem.split('-').collect();
        let taxpayer = parts.first()?;
        let shaped = parts.len() >= Self::MINIMUM_PARTS
            && taxpayer.len() == Self::TAXPAYER_NUMBER_LENGTH
            && taxpayer.chars().all(|character| character.is_ascii_digit());
        shaped.then(|| name.to_owned())
    }
}
