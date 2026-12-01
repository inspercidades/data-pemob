# Write the PEMOB portal exports for the 2025 and 2026 editions.
#
# Run from the project root with `Rscript R/build_pemob_portal.R`. The
# script writes `data/portal/v1/pemob_YYYY.json` (dashboard) and
# `data/portal/v1/site/pemob-YYYY.ts` (website table). The 2019-2024 files
# stay as published: rebuilding them from the current panel would change
# their values.

source(here::here("R", "pemob_portal_export.R"))

portal_years <- c(2025L, 2026L)


# Inputs -------------------------------------------------------------------

panel <- read_pemob_portal_panel()
table_dict <- read_pemob_table_dictionary()
dashboard_dict <- read_pemob_dashboard_dictionary()
population <- read_pemob_population()

missing_pop <- setdiff(
  unique(panel$code_muni[panel$year %in% portal_years]),
  population$code_muni
)
if (length(missing_pop) > 0) {
  cli::cli_abort("No population for municipalit{?y/ies} {.val {missing_pop}}.")
}


# Build --------------------------------------------------------------------

table_rows <- build_pemob_table_export(panel, table_dict)
dashboard_rows <- build_pemob_dashboard_export(
  panel,
  dashboard_dict,
  population
)

for (y in portal_years) {
  export_pemob(dashboard_rows, y)
  ts_path <- write_pemob_site_ts(table_rows, y)
  cli::cli_alert_success(
    "Wrote {.file pemob_{y}.json} and {.file {basename(ts_path)}}."
  )
}


# Coverage -----------------------------------------------------------------

unmapped <- list_pemob_unmapped_questions(panel, table_dict, portal_years)
if (length(unmapped) > 0) {
  cli::cli_alert_info(
    "New question{?s} without a portal variable: {.val {unmapped}}."
  )
}
