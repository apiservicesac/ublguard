//! What can stop a validation before it reaches a verdict.

use std::path::PathBuf;

/// Why a document could not be validated: never a finding about the document itself.
#[derive(Debug, thiserror::Error)]
pub enum UblguardError {
    /// A file of the rule pack or the document could not be read.
    #[error("could not read {path}: {source}")]
    Unreadable {
        /// The file that could not be read.
        path: PathBuf,
        /// What the operating system answered.
        source: std::io::Error,
    },
    /// The text is not well-formed XML.
    #[error("{origin} is not well-formed XML: {reason}")]
    MalformedXml {
        /// The document or the rule file.
        origin: String,
        /// What the parser found.
        reason: String,
    },
    /// The rule pack's manifest is missing a value or holds a wrong one.
    #[error("the rule pack at {path} is not valid: {reason}")]
    InvalidRulePack {
        /// Directory of the pack.
        path: PathBuf,
        /// What is wrong.
        reason: String,
    },
    /// No stylesheet of the pack validates this kind of document.
    #[error("the rule pack has no rules for a {root} with type code {type_code:?}")]
    UnknownDocument {
        /// Local name of the document's root element.
        root: String,
        /// Its type code, when it has one.
        type_code: Option<String>,
    },
    /// A rule stylesheet uses something this engine does not run.
    #[error("{stylesheet}: {reason}")]
    UnsupportedStylesheet {
        /// The stylesheet.
        stylesheet: PathBuf,
        /// What it uses.
        reason: String,
    },
    /// An XPath expression of the rules could not be compiled or evaluated.
    #[error("the expression {expression:?} failed: {reason}")]
    Expression {
        /// The expression as written in the rules.
        expression: String,
        /// What went wrong.
        reason: String,
    },
    /// A template was called that no stylesheet of the pack defines.
    #[error("no template named {name:?}")]
    MissingTemplate {
        /// Its name.
        name: String,
    },
}

/// Result of every fallible operation of the library.
pub type UblguardResult<Value> = Result<Value, UblguardError>;
