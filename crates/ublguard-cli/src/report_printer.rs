//! Prints validation reports for people or for programs.

use std::path::Path;

use clap::ValueEnum;
use ublguard::{Severity, ValidationReport};

/// Shape of the output.
#[derive(Clone, Copy, Debug, ValueEnum)]
pub enum OutputFormat {
    /// Lines for people.
    Text,
    /// One JSON object per document.
    Json,
}

/// Writes one report at a time to standard output.
pub struct ReportPrinter {
    format: OutputFormat,
}

impl ReportPrinter {
    /// A printer in this format.
    #[must_use]
    pub fn new(format: OutputFormat) -> Self {
        Self { format }
    }

    /// Prints the report of one document.
    pub fn print(&self, document: &Path, report: &ValidationReport) {
        match self.format {
            OutputFormat::Text => Self::print_text(document, report),
            OutputFormat::Json => Self::print_json(document, report),
        }
    }

    fn print_text(document: &Path, report: &ValidationReport) {
        let verdict = if report.accepted() {
            "accepted"
        } else {
            "rejected"
        };
        println!(
            "{}: {verdict} ({}, rules {})",
            document.display(),
            report.document_kind,
            report.rules_version
        );
        for finding in &report.findings {
            let label = match finding.severity {
                Severity::Rejection => "rejection",
                Severity::Observation => "observation",
            };
            let description = finding.description.as_deref().unwrap_or("");
            println!("  {label} {}: {description}", finding.code);
            println!("    {}", finding.message);
        }
    }

    fn print_json(document: &Path, report: &ValidationReport) {
        let value = serde_json::json!({
            "document": document.display().to_string(),
            "accepted": report.accepted(),
            "report": report,
        });
        println!("{value}");
    }
}
