# PEMOB 2025 and 2026: sources and harmonization

Internal brief · 2 November 2026

The 2025 and 2026 editions extend the municipal and metropolitan PEMOB
histories while preserving earlier answers. The current panels are
[`pemob_harmonizada_2026.csv`](../../data/harmonized/pemob_harmonizada_2026.csv)
and [`pemob_metro_harmonizada_2026.csv`](../../data/harmonized/pemob_metro_harmonizada_2026.csv).
Their suffix identifies the last included edition, not a single-year dataset.

## Sources and coverage

| Edition | Municipal respondents | Metropolitan respondents | Source format |
| --- | ---: | ---: | --- |
| 2025 | 82 | 29 | Latin-1 CSV; question wording in the first row and codes in the second |
| 2026 | 96 | 37 | XLSX; question wording in the first row and codes in the second |

Counts refer to participating places in the local source files and exports.
They are not estimates for all Brazilian municipalities or metropolitan regions.
`year` identifies the survey edition; individual questions can refer to a
previous calendar year, so analysis must check their wording.

The 2025 files are `data-raw/pemob_municipal_2025(pemob_municipal_25).csv`
and `data-raw/pemob_metropolitana_2025(pemob_metropolitana_2025).csv`.
The 2026 files are `data-raw/pemob_municipal_2026.xlsx` and
`data-raw/pemob_metropolitana_2026.xlsx`. The [2026 source record](pemob-2026-ingestion.md)
documents their origin, download date and checksums.

## How harmonization changed in 2025

[`R/pemob_2025.R`](../../R/pemob_2025.R) adds a CSV reader that skips the
wording row and uses the codes as column names. It reads answers as text,
with Latin-1 encoding, and preserves literal missing-response codes such as
`NA` and `NR` for later classification.

Two municipal schema changes required explicit handling:

- The municipal transport/mobility fund question moved to source code
  `12.1.1`. The harmonized panel maps it to historical code `12.2.1`.
- The source includes `1.3.1.A`, an open-text question about other forms of
  physical integration between transport modes. The harmonizer adds the
  column to the historical schema and leaves earlier editions empty.

Municipalities join by IBGE code. The harmonizer checks state consistency
and retains historical municipality names. Metropolitan responses use a
state-and-canonical-name key, with an alias table for naming variants;
`name_metro_source` preserves the name supplied in the new source.

Both harmonizers reject unmapped question codes and duplicate place-edition
keys. They complete the panel across places and available editions, marking
absent respondents with `participated = FALSE` and leaving their answers
missing. Metropolitan data have no 2020 edition.

## How harmonization changed in 2026

[`R/pemob_2026.R`](../../R/pemob_2026.R) adds an Excel reader and reuses the
edition-independent harmonizers introduced for 2025. The reader extracts
codes from row 2, normalizes identifier headings, and discards the two empty
trailing municipal columns. It checks for duplicate codes, gaps within the
populated header, and unexpected identifiers, while preserving answer text.

After identifier normalization, the 2026 question-code sets match 2025.
The municipal fund remapping and the `1.3.1.A` column therefore continue to
apply. Question wording changes concern calendar-year references; the
consolidated codebook records each edition's wording and source code.

Four metropolitan names require aliases to existing historical identities:
Fortaleza, Sobral, Cariri, and Vale do Itajaí/Vale Europeu. These mappings
prevent renamed regions from appearing as new places. The completed history
contains 46 distinct metropolitan keys. Regression checks confirm that the
2026 append retains all earlier responses.

## Review implications

The [selection workbook](../../review/dashboard/pemob_indicator_review.xlsx)
now uses the current exports through 2026. Its municipal and metropolitan
sheets contain 299 and 307 questions, respectively, meeting the builder's
threshold of at least two valid reported answers across editions. Coverage
uses participating respondents and excludes imputed values. Existing
`Tabela?`, `Dashboard?` and `Notas` entries are preserved during regeneration.

Harmonization aligns identifiers and codes; it does not establish that every
question is ready for comparison. Type metadata for six previously reviewed
questions extend to 2026, while other metadata remain unreviewed where blank.
Nine cycling observations from 2026 remain pending in the
[review ledger](pemob-review-ledger.csv). Review those cases before using
them as anchors for treatment. The workbook's site-presence columns still
refer to the fixed 2019–2024 Observatório snapshot.

The [consolidated dictionary](../../data/dataverse_draft/codebook.csv) links
survey level, edition, source code, harmonized code and question wording.
The [workbook guide](../../review/dashboard/README.md) documents regeneration
and checks.
