//! Runs the SUNAT rule pack of the repository over a made-up invoice.

use std::path::PathBuf;

use chrono::NaiveDate;
use ublguard::{ReportingMode, UblguardError, ValidationOptions, Validator, XmlSource};

struct Fixture;

impl Fixture {
    const RULES: &'static str = "../../rules/sunat/2026.11.17";
    const INVOICE: &'static str = "tests/fixtures/20000000001-01-F001-00000001.xml";
    const INVOICE_FILE_NAME: &'static str = "20000000001-01-F001-00000001.xml";

    fn path(relative: &str) -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join(relative)
    }

    fn validator() -> Result<Validator, UblguardError> {
        Validator::open(&Self::path(Self::RULES))
    }

    fn invoice() -> Result<XmlSource, UblguardError> {
        XmlSource::from_file(&Self::path(Self::INVOICE))
    }

    fn options(mode: ReportingMode, file_name: &str) -> ValidationOptions {
        ValidationOptions {
            mode,
            file_name: Some(file_name.to_owned()),
            today: NaiveDate::from_ymd_opt(2026, 12, 2),
        }
    }
}

#[test]
fn accepts_a_well_formed_invoice() -> Result<(), UblguardError> {
    let options = Fixture::options(ReportingMode::FirstRejection, Fixture::INVOICE_FILE_NAME);
    let report = Fixture::validator()?.validate(&Fixture::invoice()?, &options)?;
    assert!(report.accepted(), "{:?}", report.findings);
    assert_eq!(report.document_kind, "invoice");
    Ok(())
}

#[test]
fn rejects_a_file_name_that_disagrees_with_the_number() -> Result<(), UblguardError> {
    let options = Fixture::options(
        ReportingMode::FirstRejection,
        "20000000001-01-F001-00000002.xml",
    );
    let report = Fixture::validator()?.validate(&Fixture::invoice()?, &options)?;
    let codes: Vec<&str> = report
        .rejections()
        .map(|finding| finding.code.as_str())
        .collect();
    assert_eq!(codes, ["1036"]);
    Ok(())
}

#[test]
fn reports_every_rejection_when_asked_to() -> Result<(), UblguardError> {
    let wrong_name = "20999999991-01-F002-00000002.xml";
    let validator = Fixture::validator()?;
    let first = validator.validate(
        &Fixture::invoice()?,
        &Fixture::options(ReportingMode::FirstRejection, wrong_name),
    )?;
    let every = validator.validate(
        &Fixture::invoice()?,
        &Fixture::options(ReportingMode::Exhaustive, wrong_name),
    )?;
    assert_eq!(first.rejections().count(), 1);
    assert!(every.rejections().count() > 1);
    Ok(())
}

#[test]
fn refuses_a_document_the_pack_does_not_know() -> Result<(), UblguardError> {
    let source = XmlSource::from_text("memory".to_owned(), "<Catalogue/>".to_owned());
    let outcome = Fixture::validator()?.validate(&source, &ValidationOptions::default());
    assert!(matches!(
        outcome,
        Err(UblguardError::UnknownDocument { .. })
    ));
    Ok(())
}
