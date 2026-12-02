//! Runs the instructions of a stylesheet over a document.

use std::collections::HashMap;
use std::rc::Rc;

use sxd_xpath::Value;
use sxd_xpath::nodeset::Node;

use sxd_document::dom::Document;

use super::context_factory::ContextFactory;
use super::expression_evaluator::ExpressionEvaluator;
use super::focus::Focus;
use super::reporting_hook::ReportingHook;
use super::result_fragments::ResultFragments;
use super::scope::Scope;
use super::template_selector::TemplateSelector;
use crate::constants::XPathFragments;
use crate::error::{UblguardError, UblguardResult};
use crate::expression::{Expression, ExpressionCompiler};
use crate::functions::ExtensionFunctions;
use crate::report::{Finding, Severity};
use crate::rules::DocumentStore;
use crate::stylesheet::{Binding, Instruction, Stylesheet, Template, ValueSource};
use crate::validation_options::ReportingMode;

/// One run of a stylesheet: walks its templates and collects what the rules report.
pub struct Runner<'run, 'document> {
    stylesheet: &'run Stylesheet,
    evaluator: ExpressionEvaluator<'run, 'document>,
    selector: TemplateSelector<'document>,
    fragments: ResultFragments<'document>,
    scope: Scope<'document>,
    mode: ReportingMode,
    child_nodes: Rc<Expression>,
    findings: Vec<Finding>,
    stopped: bool,
}

impl<'run, 'document> Runner<'run, 'document> {
    /// A run of this stylesheet.
    ///
    /// # Errors
    /// Never in practice: the fixed child-node expression always compiles.
    pub fn new(
        stylesheet: &'run Stylesheet,
        extensions: &'run ExtensionFunctions,
        documents: &'document DocumentStore,
        scratch: Document<'document>,
        mode: ReportingMode,
    ) -> UblguardResult<Self> {
        let factory = ContextFactory::new(&stylesheet.namespaces, extensions);
        Ok(Self {
            stylesheet,
            evaluator: ExpressionEvaluator::new(factory, documents),
            selector: TemplateSelector::default(),
            fragments: ResultFragments::built_on(scratch),
            scope: Scope::default(),
            mode,
            child_nodes: Rc::new(ExpressionCompiler::xpath().compile(XPathFragments::CHILD_NODES)?),
            findings: Vec::new(),
            stopped: false,
        })
    }

    /// The findings of running the stylesheet from the document's root.
    ///
    /// # Errors
    /// When the rules use something the engine cannot evaluate.
    pub fn findings_from(
        mut self,
        root: Node<'document>,
        inputs: &HashMap<String, String>,
    ) -> UblguardResult<Vec<Finding>> {
        let focus = Focus::single(root);
        for global in &self.stylesheet.globals {
            let given = global
                .external
                .then(|| inputs.get(&global.binding.name))
                .flatten();
            let value = match given {
                Some(text) => Value::String(text.clone()),
                None => self.resolve(&global.binding.value, focus)?,
            };
            self.scope.bind_global(global.binding.name.clone(), value);
        }
        self.apply_to(focus, None, &[])?;
        Ok(self.findings)
    }

    fn execute_block(
        &mut self,
        body: &[Instruction],
        focus: Focus<'document>,
        output: &mut String,
    ) -> UblguardResult<()> {
        self.scope.enter_block();
        let outcome = self.execute_all(body, focus, output);
        self.scope.leave_block();
        outcome
    }

    fn execute_all(
        &mut self,
        body: &[Instruction],
        focus: Focus<'document>,
        output: &mut String,
    ) -> UblguardResult<()> {
        for instruction in body {
            if self.stopped {
                break;
            }
            self.execute(instruction, focus, output)?;
        }
        Ok(())
    }

    fn execute(
        &mut self,
        instruction: &Instruction,
        focus: Focus<'document>,
        output: &mut String,
    ) -> UblguardResult<()> {
        match instruction {
            Instruction::Text(text) => output.push_str(text),
            Instruction::ValueOf(select) | Instruction::CopyOf(select) => {
                output.push_str(&self.evaluate(select, focus)?.string());
            }
            Instruction::Variable(binding) => {
                let value = self.resolve(&binding.value, focus)?;
                self.scope.bind(binding.name.clone(), value);
            }
            Instruction::Condition(conditional) => {
                if self.evaluate(&conditional.test, focus)?.boolean() {
                    self.execute_block(&conditional.body, focus, output)?;
                }
            }
            Instruction::Choice(choice) => {
                let mut chosen = &choice.fallback;
                for branch in &choice.branches {
                    if self.evaluate(&branch.test, focus)?.boolean() {
                        chosen = &branch.body;
                        break;
                    }
                }
                self.execute_block(chosen, focus, output)?;
            }
            Instruction::ForEach { select, body } => {
                let nodes = self.nodes_of(select, focus)?;
                let size = nodes.len();
                for (index, node) in nodes.into_iter().enumerate() {
                    if self.stopped {
                        break;
                    }
                    self.execute_block(
                        body,
                        Focus {
                            node,
                            position: index + 1,
                            size,
                        },
                        output,
                    )?;
                }
            }
            Instruction::CallTemplate { name, arguments } => {
                self.call_template(name, arguments, focus, output)?;
            }
            Instruction::ApplyTemplates {
                select,
                mode,
                arguments,
            } => {
                let arguments = self.arguments(arguments, focus)?;
                let targets = match select {
                    Some(expression) => self.nodes_of(expression, focus)?,
                    None => self.children(focus)?,
                };
                let size = targets.len();
                for (index, node) in targets.into_iter().enumerate() {
                    if self.stopped {
                        break;
                    }
                    self.apply_to(
                        Focus {
                            node,
                            position: index + 1,
                            size,
                        },
                        mode.as_deref(),
                        &arguments,
                    )?;
                }
            }
            Instruction::Message { terminate, body } => {
                let mut text = String::new();
                self.execute_block(body, focus, &mut text)?;
                if *terminate {
                    self.report(Finding::rejection(String::new(), text.trim().to_owned()));
                }
            }
            Instruction::Container(body) => self.execute_block(body, focus, output)?,
            Instruction::Ignored => {}
        }
        Ok(())
    }

    fn call_template(
        &mut self,
        name: &str,
        arguments: &[Binding],
        focus: Focus<'document>,
        output: &mut String,
    ) -> UblguardResult<()> {
        let arguments = self.arguments(arguments, focus)?;
        if ReportingHook::handles(name) {
            if let Some(finding) = ReportingHook::finding(name, &arguments) {
                self.report(finding);
            }
            return Ok(());
        }
        let stylesheet = self.stylesheet;
        let template = stylesheet
            .named(name)
            .ok_or_else(|| UblguardError::MissingTemplate {
                name: name.to_owned(),
            })?;
        self.invoke(template, &arguments, focus, output)
    }

    fn apply_to(
        &mut self,
        focus: Focus<'document>,
        mode: Option<&str>,
        arguments: &[(String, Value<'document>)],
    ) -> UblguardResult<()> {
        let stylesheet = self.stylesheet;
        let selected = self.selector.select(
            stylesheet,
            &mut self.evaluator,
            &self.scope,
            focus.node,
            mode,
        )?;
        let mut ignored_output = String::new();
        match selected {
            Some(index) => self.invoke(
                &stylesheet.templates[index],
                arguments,
                focus,
                &mut ignored_output,
            ),
            None if matches!(focus.node, Node::Root(_) | Node::Element(_)) => {
                let children = self.children(focus)?;
                let size = children.len();
                for (index, node) in children.into_iter().enumerate() {
                    if self.stopped {
                        break;
                    }
                    self.apply_to(
                        Focus {
                            node,
                            position: index + 1,
                            size,
                        },
                        mode,
                        &[],
                    )?;
                }
                Ok(())
            }
            None => Ok(()),
        }
    }

    fn invoke(
        &mut self,
        template: &Template,
        arguments: &[(String, Value<'document>)],
        focus: Focus<'document>,
        output: &mut String,
    ) -> UblguardResult<()> {
        self.scope.enter_template();
        let outcome = self
            .bind_parameters(template, arguments, focus)
            .and_then(|()| self.execute_all(&template.body, focus, output));
        self.scope.leave_template();
        outcome
    }

    fn bind_parameters(
        &mut self,
        template: &Template,
        arguments: &[(String, Value<'document>)],
        focus: Focus<'document>,
    ) -> UblguardResult<()> {
        for parameter in &template.parameters {
            let given = arguments
                .iter()
                .find(|(name, _)| *name == parameter.name)
                .map(|(_, value)| value.clone());
            let value = match given {
                Some(value) => value,
                None => self.resolve(&parameter.value, focus)?,
            };
            self.scope.bind(parameter.name.clone(), value);
        }
        Ok(())
    }

    fn arguments(
        &mut self,
        arguments: &[Binding],
        focus: Focus<'document>,
    ) -> UblguardResult<Vec<(String, Value<'document>)>> {
        arguments
            .iter()
            .map(|argument| Ok((argument.name.clone(), self.resolve(&argument.value, focus)?)))
            .collect()
    }

    fn resolve(
        &mut self,
        source: &ValueSource,
        focus: Focus<'document>,
    ) -> UblguardResult<Value<'document>> {
        match source {
            ValueSource::Expression(expression) => self.evaluate(expression, focus),
            ValueSource::Body(body) => {
                let mut text = String::new();
                self.execute_block(body, focus, &mut text)?;
                Ok(self.fragments.fragment(&text))
            }
            ValueSource::Empty => Ok(Value::String(String::new())),
        }
    }

    fn evaluate(
        &mut self,
        expression: &Expression,
        focus: Focus<'document>,
    ) -> UblguardResult<Value<'document>> {
        self.evaluator.evaluate(expression, &self.scope, focus)
    }

    fn nodes_of(
        &mut self,
        expression: &Expression,
        focus: Focus<'document>,
    ) -> UblguardResult<Vec<Node<'document>>> {
        match self.evaluate(expression, focus)? {
            Value::Nodeset(nodes) => Ok(nodes.document_order()),
            other => Err(UblguardError::Expression {
                expression: expression.text().to_owned(),
                reason: format!("selects {other:?}, not nodes"),
            }),
        }
    }

    fn children(&mut self, focus: Focus<'document>) -> UblguardResult<Vec<Node<'document>>> {
        let child_nodes = Rc::clone(&self.child_nodes);
        self.nodes_of(&child_nodes, focus)
    }

    fn report(&mut self, finding: Finding) {
        let rejects = finding.severity == Severity::Rejection;
        self.findings.push(finding);
        if rejects && self.mode == ReportingMode::FirstRejection {
            self.stopped = true;
        }
    }
}
