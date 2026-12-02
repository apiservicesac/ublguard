# Changelog

All notable changes to ublguard are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-02

### Added
- Offline validation of SUNAT electronic invoices (Factura), receipts (Boleta de venta), purchase
  settlements (Liquidación de compra), credit notes and debit notes with the rules SUNAT publishes,
  run unchanged by an engine for the subset of XSLT 1.0 they use.
- The SUNAT rule pack 2026.11.17: the portal rules of 2026-11-17 with the utilities and catalogs of
  SFS 2.6, plus the pieces SUNAT does not publish (the tax rate lookup, its rates and the dates rules
  take effect), kept apart and marked as reconstructed.
- Findings with SUNAT's own code, its description from `CatalogoErrores.xml` and the message the
  rules build; rejections and observations kept apart.
- Two modes: stop at the first rejection, as SUNAT does, or report every finding at once.
- The `ublguard` command line, with text or JSON output, the sent file name read from the document's
  file when it follows SUNAT's naming, and the validation day chosen with `--today`.
