//! The arguments of the command line and what they do.

use std::path::PathBuf;
use std::process::ExitCode;

use chrono::NaiveDate;
use clap::{Parser, ValueEnum};
use ublguard::{ReportingMode, ValidationOptions, Validator, XmlSource};

use crate::report_printer::{OutputFormat, ReportPrinter};
use crate::sent_file_name::SentFileName;

/// Where to stop validating.
#[derive(Clone, Copy, Debug, ValueEnum)]
enum StopAt {
    /// At the first rejection, as the tax authority does.
    First,
    /// Never: report every finding.
    Never,
}

/// Validates UBL electronic invoices offline against the tax authority's own rules.
#[derive(Debug, Parser)]
#[command(name = "ublguard", version, about)]
pub struct CommandLine {
    /// Directory of the rule pack.
    #[arg(long, env = "UBLGUARD_RULES")]
    rules: PathBuf,
    /// Where to stop.
    #[arg(long, value_enum, default_value = "first")]
    stop_at: StopAt,
    /// Name of the file as sent to the tax authority; by default the document's file name when it has that shape.
    #[arg(long)]
    file_name: Option<String>,
    /// Day to validate on, as YYYY-MM-DD; today by default.
    #[arg(long)]
    today: Option<NaiveDate>,
    /// How to print the result.
    #[arg(long, value_enum, default_value = "text")]
    format: OutputFormat,
    /// Documents to validate.
    #[arg(required = true)]
    documents: Vec<PathBuf>,
}

impl CommandLine {
    /// Validates every document; fails when one is rejected or cannot be validated.
    pub fn execute(self) -> ExitCode {
        let validator = match Validator::open(&self.rules) {
            Ok(validator) => validator,
            Err(error) => {
                eprintln!("ublguard: {error}");
                return ExitCode::from(2);
            }
        };
        let options = ValidationOptions {
            mode: match self.stop_at {
                StopAt::First => ReportingMode::FirstRejection,
                StopAt::Never => ReportingMode::Exhaustive,
            },
            file_name: self.file_name.clone(),
            today: self.today,
        };
        let printer = ReportPrinter::new(self.format);
        let mut all_accepted = true;
        for document in &self.documents {
            let options = ValidationOptions {
                file_name: options
                    .file_name
                    .clone()
                    .or_else(|| SentFileName::from_path(document)),
                ..options.clone()
            };
            let outcome = XmlSource::from_file(document)
                .and_then(|source| validator.validate(&source, &options));
            match outcome {
                Ok(report) => {
                    all_accepted &= report.accepted();
                    printer.print(document, &report);
                }
                Err(error) => {
                    all_accepted = false;
                    eprintln!("ublguard: {}: {error}", document.display());
                }
            }
        }
        if all_accepted {
            ExitCode::SUCCESS
        } else {
            ExitCode::FAILURE
        }
    }
}
