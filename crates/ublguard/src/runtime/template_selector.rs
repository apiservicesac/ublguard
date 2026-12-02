//! Chooses the template `xsl:apply-templates` runs for a node.

use std::collections::HashMap;
use std::collections::hash_map::Entry;

use sxd_xpath::Value;
use sxd_xpath::nodeset::{Node, Nodeset};

use super::expression_evaluator::ExpressionEvaluator;
use super::focus::Focus;
use super::scope::Scope;
use crate::error::UblguardResult;
use crate::stylesheet::Stylesheet;

/// Finds the matching template of highest priority, the last one winning ties.
#[derive(Default)]
pub struct TemplateSelector<'document> {
    matched_nodes: HashMap<usize, Nodeset<'document>>,
}

impl<'document> TemplateSelector<'document> {
    /// Index of the template for the node in this mode, if any matches.
    ///
    /// # Errors
    /// When the pattern of a candidate template cannot be evaluated.
    pub fn select(
        &mut self,
        stylesheet: &Stylesheet,
        evaluator: &mut ExpressionEvaluator<'_, 'document>,
        scope: &Scope<'document>,
        node: Node<'document>,
        mode: Option<&str>,
    ) -> UblguardResult<Option<usize>> {
        let mut chosen: Option<(usize, f64)> = None;
        for (index, template) in stylesheet.templates.iter().enumerate() {
            let Some(pattern) = &template.pattern else {
                continue;
            };
            if template.mode.as_deref() != mode {
                continue;
            }
            if let Entry::Vacant(vacant) = self.matched_nodes.entry(index) {
                let root = Focus::single(node).document_root();
                let matched = match evaluator.evaluate(pattern.selection(), scope, root)? {
                    Value::Nodeset(nodes) => nodes,
                    _ => Nodeset::new(),
                };
                vacant.insert(matched);
            }
            let matches = self
                .matched_nodes
                .get(&index)
                .is_some_and(|nodes| nodes.contains(node));
            let better = chosen.is_none_or(|(_, priority)| template.priority >= priority);
            if matches && better {
                chosen = Some((index, template.priority));
            }
        }
        Ok(chosen.map(|(index, _)| index))
    }
}
