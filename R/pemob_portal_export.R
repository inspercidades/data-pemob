# Build the PEMOB portal exports from the harmonized municipal panel.
#
# Two exports share the same frozen dictionaries:
#
# - `data/portal/v1/pemob_YYYY.json`: dashboard items with scaled values
#   (share, max, per capita), one file per edition.
# - `data/portal/v1/site/pemob-YYYY.ts`: the table items the ONMS website
#   bundles (`export const variaveis: PEMOBCityData[]`).
#
# Labels, `is_dashboard` flags and scaling rules come from the dictionaries
# frozen with the 2019-2024 export, so new editions keep the same variables.

source(here::here("R", "pemob_helpers.R"))

pemob_portal_id_cols <- c("code_muni", "name_muni", "abbrev_state", "year")


# Inputs -------------------------------------------------------------------

read_pemob_portal_panel <- function(
  path = here::here("data", "harmonized", "pemob_harmonizada_2026.csv")
) {
  if (!file.exists(path)) {
    cli::cli_abort("The harmonized panel {.file {path}} does not exist.")
  }

  panel <- readr::read_delim(
    path,
    delim = ";",
    col_types = readr::cols(.default = readr::col_character()),
    na = character(),
    show_col_types = FALSE
  )
  respondents <- panel |>
    dplyr::filter(.data$participated == "TRUE") |>
    dplyr::select(-"participated") |>
    dplyr::mutate(
      code_muni = as.numeric(.data$code_muni),
      year = as.integer(.data$year)
    )

  long <- respondents |>
    tidyr::pivot_longer(
      cols = !dplyr::all_of(pemob_portal_id_cols),
      names_to = "code_variable",
      values_to = "value"
    ) |>
    dplyr::mutate(value = dplyr::na_if(.data$value, ""))

  parsed <- parse_pemob_response(long$value)
  long$value_num <- parsed$parsed_value

  return(long)
}

read_pemob_table_dictionary <- function(
  path = here::here("data", "portal", "v1", "dict_portal_v1.csv")
) {
  dict <- readr::read_delim(
    path,
    delim = ";",
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  dict <- dict |>
    dplyr::select(
      "code_variable",
      "label",
      "label_pergunta",
      "is_dashboard",
      "is_tabela"
    ) |>
    dplyr::mutate(
      is_dashboard = as.integer(.data$is_dashboard),
      is_tabela = as.integer(.data$is_tabela)
    )

  return(dict)
}

read_pemob_dashboard_dictionary <- function(
  path = here::here("data", "portal", "v1", "dict_dashboard_v1.csv")
) {
  spec <- readr::read_csv(
    path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  unknown <- setdiff(spec$desc_scaled, c("share", "max", "per_capita"))
  if (length(unknown) > 0) {
    cli::cli_abort("Unknown scaling rule{?s}: {.val {unknown}}.")
  }

  return(spec)
}

read_pemob_population <- function(
  path = here::here("data", "portal", "v1", "pop_muni_2022.csv")
) {
  pop <- readr::read_csv(
    path,
    col_types = readr::cols(code_muni = "d", pop = "d"),
    show_col_types = FALSE
  )

  return(pop)
}


# Table export (website) ---------------------------------------------------

build_pemob_table_export <- function(long, dict) {
  table_rows <- long |>
    dplyr::left_join(dict, by = "code_variable") |>
    dplyr::mutate(
      # Anything on the dashboard also goes to the table.
      is_tabela = dplyr::if_else(
        .data$is_dashboard == 1L & .data$is_tabela == 0L,
        1L,
        .data$is_tabela
      ),
      is_dashboard = .data$is_dashboard == 1L,
      value = .data$value_num
    ) |>
    dplyr::filter(.data$is_tabela == 1L)

  table_rows <- table_rows |>
    dplyr::select(
      dplyr::all_of(pemob_portal_id_cols),
      "label",
      "value",
      "label_pergunta",
      "is_dashboard"
    )

  return(table_rows)
}

nest_pemob_table <- function(table_rows, y) {
  edition <- dplyr::filter(table_rows, .data$year == y)
  if (nrow(edition) == 0) {
    cli::cli_abort("No table data for {y}.")
  }

  nested <- edition |>
    dplyr::select(-"year") |>
    dplyr::group_by(.data$code_muni, .data$name_muni, .data$abbrev_state) |>
    tidyr::nest() |>
    dplyr::ungroup() |>
    dplyr::rename(
      "CÓDIGO" = "code_muni",
      "Município" = "name_muni",
      "UF" = "abbrev_state"
    )

  return(nested)
}

format_pemob_site_ts <- function(nested) {
  # The website shows the state next to each municipality name.
  site <- nested |>
    dplyr::mutate(`Município` = paste0(.data$`Município`, " (", .data$UF, ")"))

  json <- jsonlite::toJSON(site, na = "null")
  body <- jsonlite::prettify(json, indent = 2)
  ts <- paste0(
    'import type { PEMOBCityData } from "../types"\n\n',
    "export const variaveis: PEMOBCityData[] = \n",
    body
  )

  return(ts)
}

write_pemob_site_ts <- function(
  table_rows,
  y,
  outdir = here::here("data", "portal", "v1", "site")
) {
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
  }
  path <- file.path(outdir, glue::glue("pemob-{y}.ts"))
  ts <- format_pemob_site_ts(nest_pemob_table(table_rows, y))
  writeLines(ts, path, sep = "", useBytes = TRUE)

  return(invisible(path))
}


# Dashboard export (v1 JSON) -----------------------------------------------

scale_pemob_dashboard_shares <- function(rows) {
  totals <- rows |>
    dplyr::select(
      "code_muni",
      "year",
      share_total = "code_variable",
      share_value = "value_num"
    )

  shares <- rows |>
    dplyr::filter(.data$desc_scaled == "share") |>
    dplyr::left_join(totals, by = c("code_muni", "year", "share_total")) |>
    dplyr::mutate(
      value_scaled = scale_pemob_share(.data$value_num, .data$share_value),
      # Shares above 100% are reporting errors.
      value_scaled = dplyr::if_else(
        .data$value_scaled > 100,
        NA,
        .data$value_scaled
      ),
      label = stringr::str_replace(.data$label, "Número de ", "Percentual de "),
      label = dplyr::if_else(
        !stringr::str_detect(.data$label, "Percentual|percen"),
        paste(.data$label, "- Percentual do total"),
        .data$label
      )
    )

  return(shares)
}

scale_pemob_dashboard_max <- function(rows) {
  maxima <- rows |>
    dplyr::filter(.data$desc_scaled == "max") |>
    dplyr::mutate(
      value_scaled = scale_pemob_max(.data$value_num),
      .by = c("code_variable", "year")
    ) |>
    dplyr::filter(!is.na(.data$value_num))

  return(maxima)
}

scale_pemob_dashboard_per_capita <- function(rows, pop) {
  per_capita <- rows |>
    dplyr::filter(.data$desc_scaled == "per_capita") |>
    dplyr::left_join(pop, by = "code_muni") |>
    dplyr::mutate(value_pop_scaled = .data$value_num / .data$pop) |>
    dplyr::mutate(
      value_scaled = scale_pemob_max(.data$value_pop_scaled),
      .by = c("code_variable", "year")
    ) |>
    # The dashboard reports per capita values per 10,000 inhabitants.
    dplyr::mutate(value_num = .data$value_pop_scaled * 10000)

  return(per_capita)
}

build_pemob_dashboard_export <- function(long, spec, pop) {
  rows <- dplyr::inner_join(long, spec, by = "code_variable")

  tables <- list(
    scale_pemob_dashboard_shares(rows),
    scale_pemob_dashboard_max(rows),
    scale_pemob_dashboard_per_capita(rows, pop)
  )
  tables <- lapply(tables, \(tbl) {
    tbl |>
      dplyr::arrange(.data$code_variable) |>
      dplyr::arrange(.data$year)
  })

  dashboard <- dplyr::bind_rows(tables) |>
    dplyr::mutate(is_dashboard = TRUE) |>
    dplyr::select(
      "code_muni",
      "name_muni",
      "abbrev_state",
      "label",
      value = "value_num",
      "label_pergunta",
      "is_dashboard",
      "desc_scaled",
      "value_scaled",
      "year"
    )

  return(dashboard)
}

export_pemob <- function(
  dat,
  y,
  outdir = here::here("data", "portal", "v1"),
  export = TRUE,
  print = FALSE
) {
  edition <- dplyr::filter(dat, .data$year == y)
  if (nrow(edition) == 0) {
    cli::cli_abort("No dashboard data for {y}.")
  }

  data_portal <- edition |>
    dplyr::group_by(.data$code_muni, .data$name_muni, .data$abbrev_state) |>
    tidyr::nest() |>
    dplyr::ungroup() |>
    dplyr::rename(
      "CÓDIGO" = "code_muni",
      "Município" = "name_muni",
      "UF" = "abbrev_state"
    )

  if (export) {
    if (!dir.exists(outdir)) {
      dir.create(outdir, recursive = TRUE)
    }
    jsonlite::write_json(
      data_portal,
      file.path(outdir, glue::glue("pemob_{y}.json")),
      na = "null"
    )
  }

  if (print) {
    return(data_portal)
  }
  return(invisible(NULL))
}


# Coverage -----------------------------------------------------------------

# New questions are answered in `years` but never before them. A question is
# unmapped when the portal dictionary has no label for it.
list_pemob_unmapped_questions <- function(long, dict, years) {
  answered <- dplyr::filter(long, !is.na(.data$value))
  answered_new <- unique(answered$code_variable[answered$year %in% years])
  answered_before <- unique(answered$code_variable[answered$year < min(years)])
  new_questions <- setdiff(answered_new, answered_before)

  labelled <- dict$code_variable[!is.na(dict$label)]
  unmapped <- sort(setdiff(new_questions, labelled))

  return(unmapped)
}
