# Rebuild the harmonized PEMOB datasets from the source files.
#
# Run from the project root with `Rscript R/build_pemob.R`. The historical
# scripts write the 2019–2024 histories to `data/harmonized/`; the next steps append the
# 2025 and 2026 surveys. The last step treats the fare and cycling
# series: it applies review decisions and fills one-edition gaps.

source(here::here("R", "pemob_2026.R"))

run_pemob_script <- function(file) {
  cli::cli_h1("Running {.file {file}}")
  source(here::here("R", file), local = new.env())
  return(invisible(NULL))
}


# Build --------------------------------------------------------------------

run_pemob_script("pemob.R")
run_pemob_script("pemob_metropolitana.R")

cli::cli_h1("Appending 2025")
build_pemob_2025()
cli::cli_h1("Appending 2026")
pemob <- build_pemob_2026()


# Checks -------------------------------------------------------------------

check_pemob_keys <- function(dat, key_col, label) {
  if (anyDuplicated(dat[c(key_col, "year")])) {
    cli::cli_abort("The {label} output has duplicate place-year keys.")
  }

  coverage <- dat |>
    dplyr::summarise(
      places = dplyr::n(),
      respondents = sum(participated),
      .by = year
    ) |>
    dplyr::arrange(year)

  cli::cli_h2("{label} coverage")
  cli::cli_bullets(stats::setNames(
    paste0(
      coverage$year,
      ": ",
      coverage$respondents,
      " respondents of ",
      coverage$places,
      " places"
    ),
    rep("*", nrow(coverage))
  ))
  return(invisible(coverage))
}

check_pemob_keys(pemob$municipal, "code_muni", "Municipal")
check_pemob_keys(pemob$metro, "metro_key", "Metropolitan")


# Treatment ----------------------------------------------------------------

cli::cli_h1("Treating fare and cycling series")
source(here::here("R", "pemob_treatment.R"))
treatment <- build_pemob_treatment()
