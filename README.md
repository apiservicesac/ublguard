# ublguard

Validates UBL electronic invoices offline with the rules of the tax authority itself, starting with
SUNAT (Peru).

SUNAT publishes the rules it checks every invoice against as XSLT stylesheets. ublguard runs those
stylesheets unchanged, on your machine, in milliseconds, and answers with SUNAT's own codes: the same
rejections and observations SUNAT would return, before the document is sent.

```text
$ ublguard --rules rules/sunat/2026.11.17 20000000001-01-F001-00000002.xml
20000000001-01-F001-00000002.xml: rejected (invoice, rules 2026.11.17)
  rejection 1036: Número de documento en el nombre del archivo no coincide con el consignado en el contenido del XML
    INFO : errorCode 1036 (nodo: "Invoice/cbc:ID" valor: "F001-00000001")
```

## Why

- **The rules SUNAT runs today.** SUNAT's free billing software (SFS) and the validators built on it
  carry older rules: for the Factura alone, SFS 2.6 lacks 58 of the codes SUNAT checks today and still
  applies rules SUNAT has relaxed. ublguard ships the rules of SUNAT's portal.
- **Offline and fast.** No web service, no Java, no account: one binary or one library call, about
  25 ms per document.
- **New rules are data, not code.** A new SUNAT release is a new rule pack; the engine does not change.

## Status

0.1.0 is the first release. It validates:

| Document | Root element | Type code |
|---|---|---|
| Factura | `Invoice` | 01 |
| Boleta de venta | `Invoice` | 03 |
| Liquidación de compra | `Invoice` | 04 |
| Nota de crédito | `CreditNote` | |
| Nota de débito | `DebitNote` | |

Dispatch guides, daily summaries, voided documents, retentions and perceptions come next: their
stylesheets are already in the rule pack.

## Install

Download the archive for your system from the
[releases](https://github.com/apiservicesac/ublguard/releases): it holds the `ublguard` binary and the
`rules` directory. Or build it, with Docker as the only requirement:

```bash
make build
```

## Use

```bash
ublguard --rules rules/sunat/2026.11.17 invoice.xml          # stop at the first rejection, as SUNAT does
ublguard --rules rules/sunat/2026.11.17 --stop-at never *.xml # every finding of every document
ublguard --rules rules/sunat/2026.11.17 --format json invoice.xml
```

- SUNAT checks the document against the name of the file it was sent in
  (`RUC-TYPE-SERIES-NUMBER.xml`). ublguard takes that name from the file when it has that shape, from
  `--file-name` when given, or builds it from the document.
- `--today 2026-12-02` validates as on another day; by default it is today in Lima.
- `UBLGUARD_RULES` can stand for `--rules`.
- The exit code is 0 when every document is accepted, 1 when one is rejected and 2 when the rule pack
  cannot be opened.

As a library:

```rust
use ublguard::{ValidationOptions, Validator, XmlSource};

let validator = Validator::open("rules/sunat/2026.11.17".as_ref())?;
let report = validator.validate(&XmlSource::from_file("invoice.xml".as_ref())?, &ValidationOptions::default())?;
for finding in report.rejections() {
    println!("{} {}", finding.code, finding.description.as_deref().unwrap_or_default());
}
```

## How it works

SUNAT's stylesheets were written for IBM DataPower and use a small part of XSLT 1.0: named templates,
`xsl:key`, catalogs opened with `document()`, EXSLT regular expressions and dates, `dyn:evaluate` and a
few DataPower extensions. ublguard reads them into instructions and runs them with its own interpreter
on [sxd-xpath](https://github.com/shepmaster/sxd-xpath) for XPath 1.0, with
[fancy-regex](https://github.com/fancy-regex/fancy-regex) for the patterns SUNAT writes with
lookaround. Calls to `rejectCall` and `addWarning` become findings.

Where DataPower and the XPath 1.0 standard differ from what a strict processor does, ublguard follows
DataPower, because that is what SUNAT runs: a variable the rules never define is the empty string, and
`not (x)` with a space is a function call. sxd-xpath is kept in `vendor/` with fixes to its comparisons
of node-sets, which did not follow XPath 1.0.

## Rule packs

A rule pack is a directory with a `pack.toml` and the files of one version of the rules. See
[docs/rule-packs.md](docs/rule-packs.md) for its layout and for what the SUNAT pack adds to what SUNAT
publishes.

## Limitations

- No XML Schema validation and no check of the digital signature yet.
- Some pieces SUNAT does not publish are reconstructed: the IGV rate by issue date in particular is
  taken from the laws and still awaits a check against SUNAT's answers.
- ublguard is not affiliated with SUNAT. When it and SUNAT disagree, SUNAT is right: please
  [report it](CONTRIBUTING.md).

## License

[Apache License 2.0](LICENSE). The rules are SUNAT's; see [NOTICE](NOTICE).

Built by [API SERVICE S.A.C.](https://apiservicesac.com)
