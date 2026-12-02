//! `key()`: the nodes an `xsl:key` indexes under a value.

use std::sync::Arc;

use sxd_xpath::context::Evaluation;
use sxd_xpath::function::{Args, Error, Function};
use sxd_xpath::nodeset::{Node, Nodeset};
use sxd_xpath::{Context, Value};

use crate::stylesheet::KeyDefinition;

/// Finds the nodes of the document whose key value is one of the given values.
pub struct KeyLookup {
    keys: Arc<[KeyDefinition]>,
    namespaces: Arc<[(String, String)]>,
}

impl KeyLookup {
    /// The function, over the keys of a stylesheet.
    #[must_use]
    pub fn new(keys: Arc<[KeyDefinition]>, namespaces: Arc<[(String, String)]>) -> Self {
        Self { keys, namespaces }
    }

    fn strings_of(value: Value<'_>) -> Vec<String> {
        match value {
            Value::Nodeset(nodes) => nodes
                .document_order()
                .iter()
                .map(Node::string_value)
                .collect(),
            other => vec![other.into_string()],
        }
    }

    fn plain_context<'document>(&self) -> Context<'document> {
        let mut context = Context::new();
        for (prefix, namespace_uri) in self.namespaces.iter() {
            context.set_namespace(prefix, namespace_uri);
        }
        context
    }
}

impl Function for KeyLookup {
    fn evaluate<'document>(
        &self,
        context: &Evaluation<'_, 'document>,
        arguments: Vec<Value<'document>>,
    ) -> Result<Value<'document>, Error> {
        let mut arguments = Args(arguments);
        arguments.exactly(2)?;
        let wanted = Self::strings_of(arguments.0.pop().ok_or(Error::ArgumentMissing)?);
        let name = arguments.pop_string()?;
        let root = Node::Root(context.node.document().root());
        let plain = self.plain_context();
        let failure = |error: crate::error::UblguardError| Error::Other(error.to_string());
        let mut found = Nodeset::new();
        for definition in self.keys.iter().filter(|candidate| candidate.name == name) {
            let Value::Nodeset(candidates) = definition
                .pattern
                .selection()
                .evaluate(&plain, root)
                .map_err(failure)?
            else {
                continue;
            };
            for candidate in candidates.document_order() {
                let values = Self::strings_of(
                    definition
                        .usage
                        .evaluate(&plain, candidate)
                        .map_err(failure)?,
                );
                if values.iter().any(|value| wanted.contains(value)) {
                    found.add(candidate);
                }
            }
        }
        Ok(Value::Nodeset(found))
    }
}
