//! A rule stylesheet with every file it includes.

use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::Arc;

use super::binding::GlobalBinding;
use super::key_definition::KeyDefinition;
use super::template::Template;

/// Everything a rule stylesheet and its includes declare.
#[derive(Debug)]
pub struct Stylesheet {
    /// File it was read from.
    pub path: PathBuf,
    /// Templates in document order, includes in place.
    pub templates: Vec<Template>,
    /// Index of each named template; a later definition wins.
    pub named_templates: HashMap<String, usize>,
    /// Keys `key()` can look up.
    pub keys: Arc<[KeyDefinition]>,
    /// Top-level variables and parameters, in document order.
    pub globals: Vec<GlobalBinding>,
    /// Namespace prefixes the expressions use.
    pub namespaces: Arc<[(String, String)]>,
}

impl Stylesheet {
    /// The template with this name.
    #[must_use]
    pub fn named(&self, name: &str) -> Option<&Template> {
        self.named_templates
            .get(name)
            .map(|index| &self.templates[*index])
    }
}
