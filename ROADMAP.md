# PEMOB roadmap

Updated 4 December 2026. This file is the single source for priorities and
status of the harmonization pipeline.

Dashboard, table and site work moved to
[onms-painel-mobilidade](https://github.com/inspercidades/onms-painel-mobilidade)
on 4 December 2026. That repository downloads the files this pipeline
publishes as release assets; its roadmap covers the redesign and the data
handoff.

## Deliverables, in order

1. **Harmonized dataset on Dataverse.** Municipal and metropolitan PEMOB
   2019–2026, rebuilt from the source files, with reported values, treated
   values, and treatment flags.
2. **Question registry.** One tracked table that replaces the manual
   classification of survey questions behind the Observatório products.

## Decisions

| Date | Decision |
|---|---|
| 2026-10-17 | Metropolitan regions are keyed by state plus a reviewed alias table. |
| 2026-10-18 | The Dataverse dataset is the first deliverable. |
| 2026-10-18 | Interpolation enters the first release, limited to the easy cases defined below. |
| 2026-10-19 | Dataverse files use the long layout in Phase 4. |
| 2026-12-04 | Dataverse drafts are published as GitHub prereleases, not tracked in Git. |
| 2026-12-04 | Dashboard, table and site tooling leave this repository for `onms-painel-mobilidade`. |
| 2026-12-11 | The data behind the website goes out as a regular release (`v2026.12.0`), built at `e16dcc5` with the same data files as `draft-2026-12-04`. |

## Status

| Area | State |
|---|---|
| Rebuild | `Rscript R/build_pemob.R` rebuilds 2019–2026 from `data-raw/` in one run. Municipal: 120 places, with 64, 32, 62, 64, 67, 70, 82, and 96 respondents from 2019 to 2026. Metropolitan: 46 regions, with 22, 13, 6, 13, 29, 29, and 37 respondents in 2019 and 2021–2026. Every place-year carries `participated`. |
| Parsing | Currency, decimal commas, `km` suffixes, Excel dates, and missing tokens (`NA`, `NR`, `ND`, `-`) are parsed and tested. Ambiguous separators go to review. |
| Review layer | 87 cycling candidates in `docs/internal/pemob-review-ledger.csv`, including nine from 2026. All remain pending. |
| Interpolation | `R/pemob_treatment.R` fills 118 one-edition gaps. Masking errors are in `data/diagnostics/pemob_masking_validation.csv`. |
| Dataverse draft | `R/pemob_dataverse.R` writes the long files, participation, codebook, treatment ledger, and manifest. The first draft is the prerelease [`draft-2026-12-04`](https://github.com/inspercidades/data-pemob/releases/tag/draft-2026-12-04). The same data files are in release [`v2026.12.0`](https://github.com/inspercidades/data-pemob/releases/tag/v2026.12.0), which feeds the 2025 and 2026 editions on the ONMS website. Not yet published on Dataverse. |
| Question registry | `R/build_pemob_question_registry.R` writes 815 question rows (473 municipal, 342 metropolitan), evidence tables, and eligibility scores to `data/registry/`. Most metadata and all but one of 233 concept candidates await review. |
| Environment | `renv.lock` pins the packages listed in `DESCRIPTION`; no CI. All tests pass with `Rscript tests/test-pemob.R`. |

## Phase 2. One connected harmonization pipeline (done)

One command rebuilds both datasets from `data-raw/` in a fresh checkout. Keys
are unique, and every place-year is a source respondent or marked as
nonparticipating. `Rscript R/check_pemob_baseline.R` compares the rebuilt
history with the 2024 workbook. Correction tables in `data-raw/` repair
misplaced 2019 and 2020 codes (`pemob_code_repairs.csv`), relink questions
paired by position (`pemob_crosswalk_corrections.csv`), list codes an edition
lacks (`pemob_crosswalk_gaps.csv`), and label the 2019 checkbox options
(`pemob_range_options.csv`).

## Phase 3. Reporting quality and interpolation

Scope: fares (`3.1.1.A`) and cycling infrastructure (`1.6.1.G` ciclovias,
`1.6.1.H` ciclofaixas). Other variables ship as reported values.

### Corrections

Review the cycling candidates with the most leverage first: São Vicente
(17,600 km in 2024, 17.6 in 2025), Macaé 2025 (16,430 and 13,163 km), and São
Bernardo do Campo (`1.320 Km`). Correct a value only with evidence; record
unresolved suspects as excluded from the treated series or leave them flagged.
Never divide by 1,000 automatically.

### Interpolation: easy cases

`R/pemob_treatment.R` writes the treated series to
`data/treated/pemob_target_treated.csv`, with a status and method for every
cell. A gap is a missing value in an edition the municipality skipped or
marked `NR`. Endpoints must be reported, accepted, or corrected values;
pending review candidates are not endpoints.

1. **Fares, reconstructed.** The next edition reports the previous fare
   (`3.1.1.B`) and the month of the last adjustment (`3.1.1.C`). An adjustment
   before the gap year means the next edition's fare was in force all year.
   An adjustment after the gap year means the previous fare was in force, if
   it equals the fare of the edition before the gap. An adjustment during the
   gap year leaves the gap unfilled. Flag the value as reconstructed.
2. **Equal endpoints.** Carry the common value when both endpoints are parsed,
   unflagged, and in the same unit. Flag it as interpolated.
3. **Cycling, unequal endpoints.** Use linear interpolation between unflagged,
   same-unit endpoints. Flag it as interpolated.
4. **Not filled.** Fares adjusted during the gap year or with a previous
   fare that contradicts the earlier edition, unequal fare endpoints without
   adjustment records, gaps longer than one edition, leading or trailing gaps,
   flagged endpoints, and unparsed responses.

`data/diagnostics/pemob_treatment_counts.csv` counts cells by variable, year,
and status.

- [x] Fill the easy cases and report masking errors and status counts.
- [ ] Review the cycling candidates; corrections and exclusions change which
  endpoints are usable.

## Phase 4. Dataverse release

The long files hold one row per place, edition, and question, with
`value_raw`, `value_num`, `missing_code`, `value_treated`, and
`treatment_status`. `value_type` and `unit` come from the registry.

- [x] Write municipal and metropolitan long files, a participation table, the
  codebook, the treatment ledger, and a manifest with the Git commit.
- [x] Publish the draft as a GitHub prerelease (`draft-2026-12-04`).
- [ ] Publish the dataset on Dataverse.

**Done when** the dataset is published and the files match a fresh rebuild.

## Phase 5. Question registry

The registry has one row per question code and level, seeded from
`data/portal/v1/dict_portal_v1.csv` and checked against the older
dictionaries, the category tree, and the live-site snapshots in `data-raw/`.

- [x] Build the registry, the question and category evidence, and the
  eligibility scores.
- [ ] Review the concept candidates that link municipal and metropolitan
  questions.
- [ ] Review value types and units beyond the six questions done so far.

**Done when** each question has reviewed metadata, the registry has no
duplicate labels, and each excluded question has a recorded reason.

## Open questions

1. **Meaning of the missing codes.** Ask SIMU what `NA`, `NR`, and `ND` mean
   in each edition.
2. **2019 public subsidy.** The 2019 questionnaire asks for one public
   subsidy per mode; 2024 splits it into fare-benefit subsidy and direct
   subsidy (subvenção). The rebuild leaves 2019 unlinked; it could feed the
   direct subsidy instead.
