//! Reads a rule stylesheet and the files it includes.

use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};

use sxd_document::dom::{ChildOfRoot, Element};

use super::binding::{Binding, GlobalBinding};
use super::compiled_stylesheet::Stylesheet;
use super::instruction::Instruction;
use super::instruction_reader::InstructionReader;
use super::key_definition::KeyDefinition;
use super::template::Template;
use crate::constants::{LanguageNamespaces, XsltAttributes, XsltElements};
use crate::error::{UblguardError, UblguardResult};
use crate::expression::{ExpressionCompiler, MatchPattern};
use crate::input::XmlSource;
use crate::resources::ResourceLocator;

/// Gathers the declarations of a stylesheet and its includes.
pub struct StylesheetReader<'reader> {
    compiler: &'reader ExpressionCompiler,
    locator: &'reader ResourceLocator,
    included: HashSet<PathBuf>,
    templates: Vec<Template>,
    keys: Vec<KeyDefinition>,
    globals: Vec<GlobalBinding>,
    namespaces: HashMap<String, String>,
}

impl<'reader> StylesheetReader<'reader> {
    /// A reader compiling expressions with this compiler and finding includes with this locator.
    #[must_use]
    pub fn new(compiler: &'reader ExpressionCompiler, locator: &'reader ResourceLocator) -> Self {
        Self {
            compiler,
            locator,
            included: HashSet::new(),
            templates: Vec::new(),
            keys: Vec::new(),
            globals: Vec::new(),
            namespaces: HashMap::new(),
        }
    }

    /// The stylesheet at this path, with every file it includes and the pack's supplements.
    ///
    /// # Errors
    /// When a file cannot be read or uses something this engine does not run.
    pub fn read(mut self, path: &Path, supplements: &[PathBuf]) -> UblguardResult<Stylesheet> {
        self.include(path)?;
        for supplement in supplements {
            self.include(supplement)?;
        }
        let named_templates = self
            .templates
            .iter()
            .enumerate()
            .filter_map(|(index, template)| template.name.clone().map(|name| (name, index)))
            .collect();
        Ok(Stylesheet {
            path: path.to_path_buf(),
            templates: self.templates,
            named_templates,
            keys: self.keys.into(),
            globals: self.globals,
            namespaces: self.namespaces.into_iter().collect::<Vec<_>>().into(),
        })
    }

    fn include(&mut self, path: &Path) -> UblguardResult<()> {
        let canonical = path
            .canonicalize()
            .map_err(|source| UblguardError::Unreadable {
                path: path.to_path_buf(),
                source,
            })?;
        if !self.included.insert(canonical.clone()) {
            return Ok(());
        }
        let package = XmlSource::from_file(&canonical)?.parse()?;
        let document = package.as_document();
        let Some(root) = document
            .root()
            .children()
            .into_iter()
            .find_map(ChildOfRoot::element)
        else {
            return Ok(());
        };
        for namespace in root.namespaces_in_scope() {
            self.namespaces
                .insert(namespace.prefix().to_owned(), namespace.uri().to_owned());
        }
        let reader = InstructionReader::new(self.compiler, &canonical);
        for declaration in InstructionReader::child_elements(root) {
            self.declare(declaration, &reader, &canonical)?;
        }
        Ok(())
    }

    fn declare(
        &mut self,
        declaration: Element<'_>,
        reader: &InstructionReader<'_>,
        path: &Path,
    ) -> UblguardResult<()> {
        if declaration.name().namespace_uri() != Some(LanguageNamespaces::XSLT) {
            return Ok(());
        }
        match declaration.name().local_part() {
            XsltElements::TEMPLATE => self.templates.push(self.template(declaration, reader)?),
            XsltElements::KEY_DECLARATION => {
                self.keys.push(self.key_definition(declaration, reader)?);
            }
            XsltElements::VARIABLE => {
                self.globals.push(GlobalBinding {
                    binding: reader.read_binding(declaration)?,
                    external: false,
                });
            }
            XsltElements::PARAMETER => {
                self.globals.push(GlobalBinding {
                    binding: reader.read_binding(declaration)?,
                    external: true,
                });
            }
            XsltElements::INCLUDE => {
                let href = reader.required(declaration, XsltAttributes::HREF)?;
                let target = self.locator.included(path, href);
                self.include(&target)?;
            }
            setting if XsltElements::OUTPUT_SETTINGS.contains(&setting) => {}
            other => {
                return Err(
                    reader.unsupported(format!("the declaration xsl:{other} is not supported"))
                );
            }
        }
        Ok(())
    }

    fn template(
        &self,
        element: Element<'_>,
        reader: &InstructionReader<'_>,
    ) -> UblguardResult<Template> {
        let pattern = element
            .attribute_value(XsltAttributes::MATCH)
            .map(|text| MatchPattern::compile(text, self.compiler))
            .transpose()?;
        let explicit_priority = element
            .attribute_value(XsltAttributes::PRIORITY)
            .map(|text| {
                text.trim()
                    .parse::<f64>()
                    .map_err(|_| reader.unsupported(format!("priority {text:?}")))
            })
            .transpose()?;
        let priority = explicit_priority
            .or_else(|| pattern.as_ref().map(MatchPattern::default_priority))
            .unwrap_or_default();
        let mut parameters: Vec<Binding> = Vec::new();
        let mut body: Vec<Instruction> = Vec::new();
        for instruction in reader.read_body(element)? {
            match instruction {
                Instruction::Variable(binding)
                    if body.is_empty() && Self::declares_parameter(element, &binding) =>
                {
                    parameters.push(binding);
                }
                other => body.push(other),
            }
        }
        Ok(Template {
            name: element
                .attribute_value(XsltAttributes::NAME)
                .map(str::to_owned),
            pattern,
            mode: element
                .attribute_value(XsltAttributes::MODE)
                .map(str::to_owned),
            priority,
            parameters,
            body,
        })
    }

    fn declares_parameter(template: Element<'_>, binding: &Binding) -> bool {
        InstructionReader::child_elements(template)
            .into_iter()
            .any(|child| {
                InstructionReader::is_xslt(child, XsltElements::PARAMETER)
                    && child.attribute_value(XsltAttributes::NAME) == Some(binding.name.as_str())
            })
    }

    fn key_definition(
        &self,
        element: Element<'_>,
        reader: &InstructionReader<'_>,
    ) -> UblguardResult<KeyDefinition> {
        Ok(KeyDefinition {
            name: reader.required(element, XsltAttributes::NAME)?.to_owned(),
            pattern: MatchPattern::compile(
                reader.required(element, XsltAttributes::MATCH)?,
                self.compiler,
            )?,
            usage: reader.expression(reader.required(element, XsltAttributes::KEY_VALUE)?)?,
        })
    }
}
