# Rule packs

A rule pack holds one version of a tax authority's rules. ublguard opens it from a directory:

```text
rules/sunat/2026.11.17/
├── pack.toml          what the pack is and which stylesheet validates each kind of document
├── commons/           the tax authority's files, unchanged
│   ├── xsl/validation/  the rule stylesheets
│   ├── error/           their utility templates
│   └── cpe/catalogo/    the catalogs and the descriptions of the error codes
└── reconstructed/
    └── commons/       what the tax authority runs but does not publish
```

The rules name their files as DataPower (`local:///commons/...`) or SFS (`../../../VALI/commons/...`)
do; ublguard resolves either inside `commons`, then inside `reconstructed/commons`.

## pack.toml

| Key | Meaning |
|---|---|
| `authority`, `version`, `source` | Whose rules, which version, where the files came from |
| `utc_offset` | Offset of the authority's time zone, for "today" |
| `supplements` | Stylesheets added after every rule stylesheet; their templates win |
| `[error_catalog]` | File, entry element and code attribute of the error descriptions |
| `[namespaces]` | Prefixes for the `file_name` expressions |
| `[[documents]]` | `kind`, root element, optional `type_code`, `stylesheet` and the XPath that builds the sent file name |

## SUNAT 2026.11.17

- `commons/xsl/validation`: the rules of SUNAT's portal dated 2026-11-17.
- `commons/error`, `commons/StringTemplates.xsl` and `commons/cpe/catalogo`: from SFS 2.6, the only
  place SUNAT publishes them.

The portal rules call pieces that are in neither download. ublguard supplies them in
`reconstructed/`:

| Piece | What it does | Where its content comes from | Checked against SUNAT |
|---|---|---|---|
| `getCurrentTaxRate` | IGV plus IPM rate on the issue date | Written for ublguard | Pending |
| `cat_tasas.xml` | General rate and the reduced rate of small restaurants and hotels by period | Ley 31556, Ley 32219 and Ley 32387 | Pending |
| `dat_fechas.xml` | Day each group of rules takes effect | `factoring` from SFS 2.6; the rest only need to be past, as the rules compare them with today | Not needed |
| `findElementInCatalogProperty` | Looks a value up in a catalog by any attribute | SFS 2.6, with the lookup SUNAT left commented out there restored | Pending |

The 2026-11-17 portal rules for DAE/SEAE and attribution documents call four more templates SUNAT does
not publish; those two kinds are not in the pack yet.
