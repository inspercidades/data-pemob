library(testthat)

source(here::here("R", "pemob_portal_export.R"))
source(here::here("R", "pemob_2026.R"))

portal_dir <- here::here("data", "portal", "v1")

read_portal_json <- function(y) {
  path <- file.path(portal_dir, glue::glue("pemob_{y}.json"))
  return(jsonlite::fromJSON(path, simplifyVector = FALSE))
}

read_site_ts_file <- function(path) {
  ts <- readr::read_file(path)
  body <- sub("^.*?= \n", "", ts)
  return(list(
    text = ts,
    data = jsonlite::fromJSON(body, simplifyVector = FALSE)
  ))
}

read_site_ts <- function(y) {
  path <- file.path(portal_dir, "site", glue::glue("pemob-{y}.ts"))
  return(read_site_ts_file(path))
}

item_keys <- function(city) {
  keys <- vapply(
    city$data,
    \(item) {
      paste(item$label, item$label_pergunta, item$is_dashboard, sep = "|")
    },
    ""
  )
  return(keys)
}

item_signature <- function(cities) {
  items <- unlist(lapply(cities, \(city) city$data), recursive = FALSE)
  fields <- vapply(items, \(item) paste(names(item), collapse = ","), "")
  return(unique(fields))
}

find_site_value <- function(site, code_muni, label_pergunta) {
  city <- Filter(\(x) x[["CÓDIGO"]] == code_muni, site$data)[[1]]
  item <- Filter(\(x) x$label_pergunta == label_pergunta, city$data)[[1]]
  return(item$value)
}

json_2024 <- read_portal_json(2024)
json_new <- list(
  `2025` = read_portal_json(2025),
  `2026` = read_portal_json(2026)
)
site_new <- list(`2025` = read_site_ts(2025), `2026` = read_site_ts(2026))


# Respondent counts -----------------------------------------------------

test_that("exports cover every municipal respondent in the brief", {
  expected <- c(`2025` = 82L, `2026` = 96L)

  for (y in names(expected)) {
    expect_length(json_new[[y]], expected[[y]])
    expect_length(site_new[[y]]$data, expected[[y]])
  }
})


# Schema -------------------------------------------------------------------

test_that("dashboard JSON keeps the 2024 schema", {
  city_keys_2024 <- names(json_2024[[1]])
  items_2024 <- item_signature(json_2024)

  for (y in names(json_new)) {
    city_keys <- unique(lapply(json_new[[y]], names))
    expect_identical(city_keys, list(city_keys_2024))
    expect_identical(item_signature(json_new[[y]]), items_2024)
  }
})

test_that("dashboard JSON only uses variables published for 2019-2024", {
  dashboard_keys <- function(cities) {
    items <- unlist(lapply(cities, \(city) city$data), recursive = FALSE)
    keys <- vapply(
      items,
      \(item) {
        paste(item$label, item$label_pergunta, item$desc_scaled, sep = "|")
      },
      ""
    )
    return(unique(keys))
  }
  published <- unique(unlist(lapply(2019:2024, \(y) {
    dashboard_keys(read_portal_json(y))
  })))

  for (y in names(json_new)) {
    expect_true(all(dashboard_keys(json_new[[y]]) %in% published))
  }
})

test_that("site files keep the website format", {
  for (y in names(site_new)) {
    site <- site_new[[y]]
    expect_match(
      site$text,
      '^import type \\{ PEMOBCityData \\} from "../types"\n\nexport const variaveis: PEMOBCityData\\[\\] = \n\\['
    )
    expect_identical(
      unique(lapply(site$data, names)),
      list(c("CÓDIGO", "Município", "UF", "data"))
    )
    expect_identical(
      item_signature(site$data),
      "label,value,label_pergunta,is_dashboard"
    )
    names_ok <- vapply(
      site$data,
      \(city) endsWith(city[["Município"]], paste0(" (", city$UF, ")")),
      TRUE
    )
    expect_true(all(names_ok))
  }
})

test_that("site files keep the labels and flags published for 2024", {
  # The published files live in the observatorio repo. Set OBSERVATORIO_DIR
  # to its checkout to run this check.
  site_repo <- Sys.getenv("OBSERVATORIO_DIR")
  skip_if(site_repo == "", "OBSERVATORIO_DIR is not set.")
  site_file <- file.path(
    site_repo,
    "src/app/dados/(dados)/pemob-dashboard/lib/data/pemob-2024.ts"
  )
  published <- read_site_ts_file(site_file)$data

  for (y in names(site_new)) {
    expect_identical(
      unique(lapply(site_new[[y]]$data, item_keys)),
      unique(lapply(published, item_keys))
    )
  }
})

# Values -------------------------------------------------------------------

test_that("site values match the raw survey files", {
  raw_2025 <- read_pemob_2025(
    here::here("data-raw", "pemob_municipal_2025(pemob_municipal_25).csv")
  )
  raw_2026 <- read_pemob_2026(
    here::here("data-raw", "pemob_municipal_2026.xlsx"),
    level = "municipal"
  )
  raw <- list(`2025` = raw_2025, `2026` = raw_2026)
  dict <- read_pemob_table_dictionary()

  cases <- tibble::tribble(
    ~year  , ~code_muni , ~code_variable , ~expected , ~dashboard ,
    "2025" ,    3304557 , "1.5.1.A"      , 3894      , FALSE      ,
    "2025" ,    3304557 , "2.3.1.A"      ,    6.7    , TRUE       ,
    "2026" ,    4106902 , "1.4.1.A"      ,   23      , TRUE       ,
    "2026" ,    4106902 , "1.5.1.A"      ,  793      , FALSE      ,
    "2026" ,    2611606 , "1.4.1.A"      ,   27      , TRUE       ,
  )

  for (i in seq_len(nrow(cases))) {
    case <- cases[i, ]
    source_row <- raw[[case$year]][["CÓDIGO IBGE"]] ==
      as.character(case$code_muni)
    source_value <- raw[[case$year]][source_row, case$code_variable]
    expect_equal(parse_pemob_response(source_value)$parsed_value, case$expected)

    question <- dict$label_pergunta[dict$code_variable == case$code_variable]
    site_value <- find_site_value(
      site_new[[case$year]],
      case$code_muni,
      question
    )
    expect_equal(site_value, case$expected)

    # The dashboard keeps raw values for max-scaled items.
    if (case$dashboard) {
      dashboard_value <- find_site_value(
        list(data = json_new[[case$year]]),
        case$code_muni,
        question
      )
      expect_equal(dashboard_value, case$expected)
    }
  }
})

# Coverage -----------------------------------------------------------------

test_that("only 1.3.1.A is a new question without a portal variable", {
  panel <- read_pemob_portal_panel()
  unmapped <- list_pemob_unmapped_questions(
    panel,
    read_pemob_table_dictionary(),
    c(2025L, 2026L)
  )

  expect_identical(unmapped, "1.3.1.A")
  expect_false("12.1.1" %in% panel$code_variable)
  expect_true(any(
    panel$code_variable == "12.2.1" & panel$year == 2026L & !is.na(panel$value)
  ))
})
