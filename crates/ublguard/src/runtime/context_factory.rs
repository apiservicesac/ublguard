//! Builds the XPath context of one evaluation.

use sxd_xpath::{Context, Value};

use super::focus::Focus;
use super::scope::Scope;
use crate::functions::ExtensionFunctions;

/// Puts namespaces, extension functions and visible variables in a fresh context.
pub struct ContextFactory<'run> {
    namespaces: &'run [(String, String)],
    extensions: &'run ExtensionFunctions,
}

impl<'run> ContextFactory<'run> {
    /// A factory for the expressions of one stylesheet.
    #[must_use]
    pub fn new(namespaces: &'run [(String, String)], extensions: &'run ExtensionFunctions) -> Self {
        Self {
            namespaces,
            extensions,
        }
    }

    /// The context for evaluating at this focus, with extra variables on top of the scope.
    #[must_use]
    pub fn build<'document>(
        &self,
        scope: &Scope<'document>,
        focus: Focus<'document>,
        extra: &[(String, Value<'document>)],
    ) -> Context<'document> {
        let mut context = Context::new();
        for (prefix, namespace_uri) in self.namespaces {
            context.set_namespace(prefix, namespace_uri);
        }
        self.extensions
            .register(&mut context, focus.position, focus.size);
        for (name, value) in scope.visible().chain(extra.iter()) {
            context.set_variable(name.as_str(), value.clone());
        }
        context
    }
}
