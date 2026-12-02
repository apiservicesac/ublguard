# Contributing to ublguard

Thanks for helping. This guide covers how to report problems, propose changes and send code.

## Report a bug or a disagreement with SUNAT

Open an [issue](https://github.com/apiservicesac/ublguard/issues/new/choose). The most useful report
is a document that ublguard judges differently from SUNAT: attach the XML with every personal or
company detail replaced, the codes SUNAT returned and the ublguard version.

Security problems are never reported in public issues: see [SECURITY.md](SECURITY.md).

## Set up

Every toolchain runs in Docker; nothing is installed on the host.

```bash
make build    # debug build
make test     # tests
make lint     # clippy, any warning fails
make format   # rustfmt
make check    # format check, clippy and tests, as CI runs them
make run ARGS="--rules rules/sunat/2026.11.17 invoice.xml"
```

## Code rules

- Rust 2024 and the current versions of every dependency, added with `cargo add`.
- Types own behaviour: no free functions; one responsibility per type, per function and per file.
- Descriptive names: no one-to-three-letter identifiers (`new` is the only exception), no leading
  underscores.
- Every fixed value lives in `constants.rs`, grouped in a type that names what it is.
- Doc comments on every public item; no comments between lines of code.
- Code, comments and documentation in English.
- The rules run as SUNAT publishes them: never change a file under `rules/<authority>/<version>/commons`.
  What SUNAT does not publish goes under `reconstructed/`, saying where it comes from.

## Commits and pull requests

- One logical change per commit, with a message that says what changed and why.
- Branch from `main`; keep `make check` green.
- User-visible changes get an entry in `CHANGELOG.md` under `Unreleased`.

## License

By contributing you agree that your contribution is licensed under the [Apache License 2.0](LICENSE).

## Releases (maintainers)

- Versions follow Semantic Versioning; the version lives in the workspace `Cargo.toml`.
- Move the `Unreleased` entries of `CHANGELOG.md` under the new version and date, commit, then tag
  `vX.Y.Z` on `main` and push the tag.
- The tag builds the binaries for Linux, macOS and Windows on GitHub Actions and publishes the release
  `ublguard vX.Y.Z` with them, the rule packs and their checksums; its notes are the `CHANGELOG.md` entry.
