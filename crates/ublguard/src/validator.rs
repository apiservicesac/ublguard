//! The entry point: validates documents with a rule pack.

use std::collections::HashMap;
use std::path::Path;
use std::sync::Arc;

use chrono::Utc;
use sxd_document::Package;
use sxd_document::dom::{ChildOfRoot, Element};
use sxd_xpath::Context;
use sxd_xpath::nodeset::Node;

use crate::constants::StylesheetInputs;
use crate::error::{UblguardError, UblguardResult};
use crate::expression::ExpressionCompiler;
use crate::functions::{CalendarClock, ExtensionFunctions};
use crate::input::XmlSource;
use crate::report::ValidationReport;
use crate::rules::{DocumentRule, RulePack};
use crate::runtime::Runner;
use crate::validation_options::ValidationOptions;

/// Validates documents against one rule pack.
pub struct Validator {
    pack: RulePack,
}

impl Validator {
    /// A validator using the pack in this directory.
    ///
    /// # Errors
    /// When the pack cannot be opened.
    pub fn open(directory: &Path) -> UblguardResult<Self> {
        Ok(Self {
            pack: RulePack::open(directory)?,
        })
    }

    /// The pack it validates with.
    #[must_use]
    pub fn pack(&self) -> &RulePack {
        &self.pack
    }

    /// What the tax authority's rules find in the document.
    ///
    /// # Errors
    /// When the document is not XML, is of a kind the pack does not know, or the rules cannot run.
    pub fn validate(
        &self,
        source: &XmlSource,
        options: &ValidationOptions,
    ) -> UblguardResult<ValidationReport> {
        let package = source.parse()?;
        let document = package.as_document();
        let root_element = document
            .root()
            .children()
            .into_iter()
            .find_map(ChildOfRoot::element)
            .ok_or_else(|| UblguardError::MalformedXml {
                origin: "document".to_owned(),
                reason: "it has no root element".to_owned(),
            })?;
        let rule = self.pack.rule_for(root_element)?;
        let stylesheet = self.pack.stylesheet(rule)?;
        let file_name = match &options.file_name {
            Some(name) => name.clone(),
            None => self.file_name(rule, root_element)?,
        };
        let offset = self.pack.utc_offset();
        let today = options
            .today
            .unwrap_or_else(|| Utc::now().with_timezone(&offset).date_naive());
        let platform_variables = Arc::new(HashMap::from([(
            StylesheetInputs::SENT_FILE_NAME_VARIABLE.to_owned(),
            file_name.clone(),
        )]));
        let extensions = ExtensionFunctions::new(
            CalendarClock::new(today, offset),
            platform_variables,
            Arc::clone(&stylesheet.keys),
            Arc::clone(&stylesheet.namespaces),
        );
        let inputs = HashMap::from([(StylesheetInputs::SENT_FILE_NAME.to_owned(), file_name)]);
        let scratch = Package::new();
        let findings = Runner::new(
            stylesheet,
            &extensions,
            self.pack.documents(),
            scratch.as_document(),
            options.mode,
        )?
        .findings_from(Node::Root(document.root()), &inputs)?;
        let errors = self.pack.errors();
        Ok(ValidationReport {
            document_kind: rule.kind.clone(),
            rules_version: self.pack.manifest().version.clone(),
            findings: findings
                .into_iter()
                .map(|finding| {
                    let description = errors.describe(&finding.code);
                    finding.described(description)
                })
                .collect(),
        })
    }

    fn file_name(&self, rule: &DocumentRule, root: Element<'_>) -> UblguardResult<String> {
        let expression = ExpressionCompiler::xpath().compile(&rule.file_name)?;
        let mut context = Context::new();
        for (prefix, namespace_uri) in &self.pack.manifest().namespaces {
            context.set_namespace(prefix, namespace_uri);
        }
        Ok(expression.evaluate(&context, Node::Element(root))?.string())
    }
}
