//! Evaluates expressions, resolving first the calls XPath 1.0 cannot run.

use std::collections::HashMap;
use std::rc::Rc;

use sxd_xpath::Value;
use sxd_xpath::nodeset::Nodeset;

use super::context_factory::ContextFactory;
use super::focus::Focus;
use super::scope::Scope;
use crate::error::UblguardResult;
use crate::expression::{DeferredFunction, Expression, ExpressionCompiler};
use crate::resources::ResourceLocator;
use crate::rules::DocumentStore;

/// Evaluates the expressions of a run, opening catalogs and compiling dynamic expressions.
///
/// A variable no binding defines is the empty string, as on DataPower, where the published rules run.
pub struct ExpressionEvaluator<'run, 'document> {
    factory: ContextFactory<'run>,
    documents: &'document DocumentStore,
    compiler: ExpressionCompiler,
    dynamic: HashMap<String, Rc<Expression>>,
}

impl<'run, 'document> ExpressionEvaluator<'run, 'document> {
    /// An evaluator opening catalogs from this store.
    #[must_use]
    pub fn new(factory: ContextFactory<'run>, documents: &'document DocumentStore) -> Self {
        Self {
            factory,
            documents,
            compiler: ExpressionCompiler::xpath(),
            dynamic: HashMap::new(),
        }
    }

    /// The value of the expression at this focus.
    ///
    /// # Errors
    /// When the expression, an argument of a deferred call or a dynamic expression fails.
    pub fn evaluate(
        &mut self,
        expression: &Expression,
        scope: &Scope<'document>,
        focus: Focus<'document>,
    ) -> UblguardResult<Value<'document>> {
        let mut extra = Vec::with_capacity(expression.deferred_calls().len());
        for call in expression.deferred_calls() {
            let argument = self.evaluate(&call.argument, scope, focus)?.string();
            let value = match call.function {
                DeferredFunction::Document => self.document(&argument),
                DeferredFunction::DynamicEvaluation => {
                    let compiled = self.dynamic_expression(&argument)?;
                    self.evaluate(&compiled, scope, focus)?
                }
            };
            extra.push((call.variable.clone(), value));
        }
        for name in expression.variables() {
            let deferred = extra.iter().any(|(bound, _)| bound == name);
            if !deferred && !scope.is_bound(name) {
                extra.push((name.clone(), Value::String(String::new())));
            }
        }
        let context = self.factory.build(scope, focus, &extra);
        expression.evaluate(&context, focus.node)
    }

    fn document(&self, reference: &str) -> Value<'document> {
        let mut nodes = Nodeset::new();
        if let Some(root) = self.documents.root(&ResourceLocator::key_of(reference)) {
            nodes.add(root);
        }
        Value::Nodeset(nodes)
    }

    fn dynamic_expression(&mut self, text: &str) -> UblguardResult<Rc<Expression>> {
        if let Some(found) = self.dynamic.get(text) {
            return Ok(Rc::clone(found));
        }
        let compiled = Rc::new(self.compiler.compile(text)?);
        self.dynamic.insert(text.to_owned(), Rc::clone(&compiled));
        Ok(compiled)
    }
}
