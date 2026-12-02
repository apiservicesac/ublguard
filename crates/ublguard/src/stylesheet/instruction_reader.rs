//! Turns the XSLT elements of a template into instructions.

use std::path::Path;

use sxd_document::dom::{ChildOfElement, Element};

use super::binding::{Binding, ValueSource};
use super::conditional::{Choice, ConditionalBody};
use super::instruction::Instruction;
use crate::constants::{LanguageNamespaces, XsltAttributes, XsltElements};
use crate::error::{UblguardError, UblguardResult};
use crate::expression::{Expression, ExpressionCompiler};

/// Reads the content of XSLT elements of one stylesheet file.
pub struct InstructionReader<'reader> {
    compiler: &'reader ExpressionCompiler,
    stylesheet: &'reader Path,
}

impl<'reader> InstructionReader<'reader> {
    /// A reader for the elements of one file.
    #[must_use]
    pub fn new(compiler: &'reader ExpressionCompiler, stylesheet: &'reader Path) -> Self {
        Self {
            compiler,
            stylesheet,
        }
    }

    /// Whether an element is the XSLT element with this local name.
    #[must_use]
    pub fn is_xslt(element: Element<'_>, local_name: &str) -> bool {
        element.name().namespace_uri() == Some(LanguageNamespaces::XSLT)
            && element.name().local_part() == local_name
    }

    /// The child elements, skipping text and comments.
    #[must_use]
    pub fn child_elements(element: Element<'_>) -> Vec<Element<'_>> {
        element
            .children()
            .into_iter()
            .filter_map(ChildOfElement::element)
            .collect()
    }

    /// The instructions of the content of an element.
    ///
    /// # Errors
    /// When an instruction is not supported or an expression is not valid.
    pub fn read_body(&self, element: Element<'_>) -> UblguardResult<Vec<Instruction>> {
        let mut instructions = Vec::new();
        for child in element.children() {
            match child {
                ChildOfElement::Element(child_element) => {
                    instructions.push(self.read_instruction(child_element)?);
                }
                ChildOfElement::Text(text) if !text.text().trim().is_empty() => {
                    instructions.push(Instruction::Text(text.text().to_owned()));
                }
                _ => {}
            }
        }
        Ok(instructions)
    }

    /// A variable, parameter or argument.
    ///
    /// # Errors
    /// When it has no name or its value is not valid.
    pub fn read_binding(&self, element: Element<'_>) -> UblguardResult<Binding> {
        let name = self.required(element, XsltAttributes::NAME)?.to_owned();
        let value = match element.attribute_value(XsltAttributes::SELECT) {
            Some(select) => ValueSource::Expression(self.expression(select)?),
            None if element.children().is_empty() => ValueSource::Empty,
            None => ValueSource::Body(self.read_body(element)?),
        };
        Ok(Binding { name, value })
    }

    /// The text of an attribute that must be present.
    ///
    /// # Errors
    /// When it is missing.
    pub fn required<'document>(
        &self,
        element: Element<'document>,
        attribute: &str,
    ) -> UblguardResult<&'document str> {
        element.attribute_value(attribute).ok_or_else(|| {
            self.unsupported(format!(
                "<{}> has no {attribute} attribute",
                element.name().local_part()
            ))
        })
    }

    /// A compiled expression.
    ///
    /// # Errors
    /// When the text is not valid XPath 1.0.
    pub fn expression(&self, text: &str) -> UblguardResult<Expression> {
        self.compiler.compile(text)
    }

    /// The error for something this engine does not run.
    #[must_use]
    pub fn unsupported(&self, reason: String) -> UblguardError {
        UblguardError::UnsupportedStylesheet {
            stylesheet: self.stylesheet.to_path_buf(),
            reason,
        }
    }

    fn read_instruction(&self, element: Element<'_>) -> UblguardResult<Instruction> {
        match element.name().namespace_uri() {
            Some(LanguageNamespaces::XSLT) => self.read_xslt(element),
            Some(LanguageNamespaces::DATAPOWER) => Ok(Instruction::Ignored),
            _ => Ok(Instruction::Container(self.read_body(element)?)),
        }
    }

    fn read_xslt(&self, element: Element<'_>) -> UblguardResult<Instruction> {
        let local_name = element.name().local_part();
        let instruction = match local_name {
            XsltElements::TEXT => Instruction::Text(Self::text_of(element)),
            XsltElements::VALUE_OF => Instruction::ValueOf(self.selected(element)?),
            XsltElements::COPY_OF => Instruction::CopyOf(self.selected(element)?),
            XsltElements::VARIABLE | XsltElements::PARAMETER => {
                Instruction::Variable(self.read_binding(element)?)
            }
            XsltElements::CONDITION => Instruction::Condition(self.conditional(element)?),
            XsltElements::CHOICE => Instruction::Choice(self.choice(element)?),
            XsltElements::FOR_EACH => Instruction::ForEach {
                select: self.selected(element)?,
                body: self.read_body(element)?,
            },
            XsltElements::CALL_TEMPLATE => Instruction::CallTemplate {
                name: self.required(element, XsltAttributes::NAME)?.to_owned(),
                arguments: self.arguments(element)?,
            },
            XsltElements::APPLY_TEMPLATES => Instruction::ApplyTemplates {
                select: element
                    .attribute_value(XsltAttributes::SELECT)
                    .map(|text| self.expression(text))
                    .transpose()?,
                mode: element
                    .attribute_value(XsltAttributes::MODE)
                    .map(str::to_owned),
                arguments: self.arguments(element)?,
            },
            XsltElements::MESSAGE => Instruction::Message {
                terminate: element.attribute_value(XsltAttributes::TERMINATE)
                    == Some(XsltAttributes::TERMINATE_YES),
                body: self.read_body(element)?,
            },
            XsltElements::ELEMENT | XsltElements::ATTRIBUTE => {
                Instruction::Container(self.read_body(element)?)
            }
            unknown => {
                return Err(
                    self.unsupported(format!("the instruction xsl:{unknown} is not supported"))
                );
            }
        };
        Ok(instruction)
    }

    fn selected(&self, element: Element<'_>) -> UblguardResult<Expression> {
        self.expression(self.required(element, XsltAttributes::SELECT)?)
    }

    fn conditional(&self, element: Element<'_>) -> UblguardResult<ConditionalBody> {
        Ok(ConditionalBody {
            test: self.expression(self.required(element, XsltAttributes::TEST)?)?,
            body: self.read_body(element)?,
        })
    }

    fn choice(&self, element: Element<'_>) -> UblguardResult<Choice> {
        let mut branches = Vec::new();
        let mut fallback = Vec::new();
        for child in Self::child_elements(element) {
            if Self::is_xslt(child, XsltElements::CHOICE_BRANCH) {
                branches.push(self.conditional(child)?);
            } else if Self::is_xslt(child, XsltElements::CHOICE_FALLBACK) {
                fallback = self.read_body(child)?;
            }
        }
        Ok(Choice { branches, fallback })
    }

    fn arguments(&self, element: Element<'_>) -> UblguardResult<Vec<Binding>> {
        Self::child_elements(element)
            .into_iter()
            .filter(|child| Self::is_xslt(*child, XsltElements::ARGUMENT))
            .map(|child| self.read_binding(child))
            .collect()
    }

    fn text_of(element: Element<'_>) -> String {
        element
            .children()
            .into_iter()
            .filter_map(ChildOfElement::text)
            .map(|text| text.text())
            .collect()
    }
}
