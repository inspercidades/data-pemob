source(here::here("R", "pemob_dataverse.R"))

codebook_fixture <- tibble::tibble(
  level = c("municipal", "municipal", "metropolitan", "metropolitan"),
  year = c(2024, 2025, 2024, 2025),
  code_variable = c("1.1", "1.1", "2.2", "2.2"),
  source_code = c("1.0", "1.1", "2.0", "2.2"),
  question_text = c(
    "Número de veículos",
    "Número de veículos",
    "Gestão",
    "Gestão"
  )
)
seed_fixture <- tibble::tibble(
  code_variable = "1.1",
  label = "Veículos",
  categoria = "Frota",
  subcategoria = "Ônibus",
  is_dashboard = "1",
  is_tabela = "1"
)
registry_fixture <- build_pemob_question_registry(
  codebook_fixture,
  seed_fixture
)
stopifnot(
  nrow(registry_fixture) == 2L,
  !anyDuplicated(registry_fixture[c("level", "code_variable")]),
  registry_fixture$label[registry_fixture$level == "municipal"] == "Veículos",
  is.na(registry_fixture$label[registry_fixture$level == "metropolitan"]),
  all(is.na(registry_fixture$concept_id)),
  all(is.na(registry_fixture$value_type)),
  all(is.na(registry_fixture$unit)),
  registry_fixture$valid_editions[registry_fixture$level == "municipal"] ==
    "2024;2025"
)

evidence_fixture <- build_pemob_question_evidence(
  codebook_fixture,
  seed_fixture,
  tibble::tibble(
    level = "municipal",
    year = 2025,
    source_code = "9.9",
    question_text = "Source-only question"
  )
)
stopifnot(
  nrow(evidence_fixture) == 5L,
  any(
    is.na(evidence_fixture$code_variable) &
      evidence_fixture$question_text == "Source-only question"
  ),
  evidence_fixture$source_code[
    evidence_fixture$year == 2024 &
      evidence_fixture$level == "municipal"
  ] ==
    "1.0"
)

dictionary_fixture <- tibble::tibble(
  level = "municipal",
  year = 2024,
  source_code = c("1.0", "1.0", "1.0", "9.9"),
  question_text = c(
    "Número de veículos",
    "Número de viagens",
    "Número de viagens",
    "Source-only question"
  )
)
dictionary_extra <- find_pemob_dictionary_evidence(
  codebook_fixture,
  dictionary_fixture
)
dictionary_evidence <- build_pemob_question_evidence(
  codebook_fixture,
  seed_fixture,
  dictionary_extra
)
stopifnot(
  nrow(dictionary_extra) == 2L,
  nrow(dictionary_evidence) == 6L,
  dictionary_evidence$source_mapping_status[
    dictionary_evidence$question_text == "Número de viagens"
  ] ==
    "unresolved_ambiguous_source_code",
  dictionary_evidence$source_mapping_status[
    dictionary_evidence$question_text == "Número de veículos" &
      dictionary_evidence$year == 2024
  ] ==
    "unresolved_ambiguous_source_code",
  is.na(dictionary_evidence$code_variable[
    dictionary_evidence$question_text == "Número de viagens"
  ]),
  dictionary_evidence$source_mapping_status[
    dictionary_evidence$question_text == "Source-only question"
  ] ==
    "unresolved_unmapped_source_code"
)

review_fixture <- tibble::tibble(
  level = "municipal",
  code_variable = "1.1",
  label = NA_character_,
  category = NA_character_,
  subcategory = NA_character_,
  mode = NA_character_,
  unit = "vehicles",
  value_type = "numeric",
  reviewed_type_editions = "2024;2025",
  concept_id = NA_character_,
  evidence = "2025 source question text and documented unit",
  reviewer = "Phase 5 review"
)
reviewed_fixture <- build_pemob_question_registry(
  codebook_fixture,
  seed_fixture,
  review_fixture
)
stopifnot(
  reviewed_fixture$unit[reviewed_fixture$level == "municipal"] == "vehicles",
  reviewed_fixture$value_type[reviewed_fixture$level == "municipal"] ==
    "numeric"
)

duplicate_seed <- dplyr::bind_rows(
  seed_fixture,
  dplyr::mutate(seed_fixture, code_variable = "3.3")
)
duplicate_book <- dplyr::bind_rows(
  codebook_fixture,
  tibble::tibble(
    level = "municipal",
    year = 2025,
    code_variable = "3.3",
    source_code = "3.3",
    question_text = "Another question"
  )
)
stopifnot(inherits(
  try(
    build_pemob_question_registry(duplicate_book, duplicate_seed),
    silent = TRUE
  ),
  "try-error"
))
bad_review <- dplyr::mutate(review_fixture, evidence = NA_character_)
stopifnot(inherits(
  try(
    build_pemob_question_registry(codebook_fixture, seed_fixture, bad_review),
    silent = TRUE
  ),
  "try-error"
))

quality_fixture <- tidyr::expand_grid(
  level = "municipal",
  code_variable = "1.1",
  year = 2021:2025,
  place_key = as.character(1:10)
) |>
  dplyr::mutate(
    participated = TRUE,
    value_raw = ifelse(place_key == "1", "1", NA_character_),
    parse_status = ifelse(place_key == "1", "parsed", "missing")
  )
numeric_fixture <- dplyr::mutate(
  reviewed_fixture,
  valid_editions = ifelse(
    level == "municipal",
    "2021;2022;2023;2024;2025",
    valid_editions
  ),
  reviewed_type_editions = ifelse(
    level == "municipal",
    "2021;2022;2023;2024;2025",
    reviewed_type_editions
  )
)
quality_result <- score_pemob_question_eligibility(
  numeric_fixture,
  quality_fixture
)
low_edition_quality <- quality_fixture |>
  dplyr::mutate(
    value_raw = ifelse(year == 2023, NA_character_, value_raw),
    parse_status = ifelse(year == 2023, "missing", parse_status)
  )
low_edition_result <- score_pemob_question_eligibility(
  numeric_fixture,
  low_edition_quality
)
low_table <- low_edition_result |>
  dplyr::filter(level == "municipal", product == "table")
stopifnot(
  low_table$editions_meeting_coverage == 4L,
  low_table$decision == "excluded",
  low_table$reason == "coverage_below_floor"
)
stopifnot(
  quality_result$decision[
    quality_result$product == "table" &
      quality_result$level == "municipal"
  ] ==
    "eligible",
  quality_result$decision[
    quality_result$product == "dashboard" &
      quality_result$level == "municipal"
  ] ==
    "excluded"
)
restricted_type <- dplyr::mutate(
  numeric_fixture,
  reviewed_type_editions = ifelse(
    level == "municipal",
    "2024;2025",
    reviewed_type_editions
  )
)
restricted_result <- score_pemob_question_eligibility(
  restricted_type,
  quality_fixture
)
stopifnot(all(
  restricted_result$decision[restricted_result$level == "municipal"] ==
    "unresolved"
))
text_result <- score_pemob_question_eligibility(
  dplyr::mutate(numeric_fixture, value_type = "text"),
  quality_fixture
)
stopifnot(all(
  text_result$decision[text_result$level == "municipal"] == "unresolved"
))

documented_options <- tibble::tibble(
  level = "municipal",
  code_variable = "1.1",
  year = 2021:2025,
  value_raw = "1",
  source_ref = "Fixture questionnaire options",
  reviewer = "Phase 5 test"
)
documented_result <- score_pemob_question_eligibility(
  dplyr::mutate(numeric_fixture, value_type = "categorical"),
  quality_fixture,
  response_options = documented_options
)
stopifnot(
  documented_result$decision[
    documented_result$level == "municipal" &
      documented_result$product == "table"
  ] ==
    "eligible"
)
partial_result <- score_pemob_question_eligibility(
  dplyr::mutate(numeric_fixture, value_type = "categorical"),
  quality_fixture,
  response_options = documented_options[1, ]
)
stopifnot(all(
  partial_result$decision[
    partial_result$level == "municipal"
  ] ==
    "unresolved"
))

category_fixture <- build_pemob_category_evidence(
  tibble::tibble(
    label = c("Shared", "Seed only"),
    categoria = "Frota",
    subcategoria = "Ônibus"
  ),
  tibble::tibble(
    categoria = "Frota",
    subcategoria = "Ônibus",
    label = "Shared"
  ),
  tibble::tibble(
    category = "Frota",
    subcategory = "Ônibus",
    label = "Shared",
    source_commit = "test-commit",
    source_path = "filter-categories.ts"
  )
)
stopifnot(
  nrow(category_fixture) == 2L,
  all(category_fixture$in_seed[category_fixture$label == "Shared"]),
  all(category_fixture$in_dim[category_fixture$label == "Shared"]),
  all(category_fixture$in_live[category_fixture$label == "Shared"]),
  !category_fixture$in_live[category_fixture$label == "Seed only"]
)

real_codebook <- build_pemob_codebook()
real_pairs <- dplyr::distinct(real_codebook, level, code_variable)
stopifnot(
  nrow(real_pairs) == 815L,
  sum(real_pairs$level == "municipal") == 473L,
  sum(real_pairs$level == "metropolitan") == 342L
)
municipal_2019 <- readr::read_csv(
  here::here("data", "dictionaries", "dicionario_variaveis_pemob_2019.csv"),
  col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE
)
municipal_entries <- tibble::tibble(
  level = "municipal",
  year = 2019,
  source_code = municipal_2019$code_variable,
  question_text = municipal_2019$name_variable
)
municipal_extra <- find_pemob_dictionary_evidence(
  real_codebook,
  municipal_entries
)
conflicting_entries <- municipal_extra |>
  dplyr::filter(source_code %in% c("4.8.1.H", "7.2.1.A"))
stopifnot(
  sum(conflicting_entries$source_code == "4.8.1.H") == 1L,
  sum(conflicting_entries$source_code == "7.2.1.A") == 3L,
  all(
    conflicting_entries$source_mapping_status ==
      "unresolved_ambiguous_source_code"
  ),
  all(is.na(conflicting_entries$code_variable))
)
live_snapshot <- readr::read_csv(
  here::here("data-raw", "pemob_live_labels_2024.csv"),
  col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE
)
stopifnot(nrow(live_snapshot) == 160L, sum(is.na(live_snapshot$label)) == 8L)

# Recovered metadata keeps the source-supported edition boundary ------------

recovered_review <- readr::read_csv(
  here::here("data-raw", "pemob_question_registry_review.csv"),
  col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE
)
recovered_codes <- c("1.6.1.G", "3.1.1.A", "1.4.5.A", "4.3.1")
recovered_rows <- recovered_review[
  match(recovered_codes, recovered_review$code_variable),
]
stopifnot(
  identical(recovered_rows$code_variable, recovered_codes),
  identical(
    recovered_rows$value_type,
    c("numeric", "numeric", "text", "categorical")
  ),
  identical(
    recovered_rows$unit,
    c("km", NA_character_, NA_character_, NA_character_)
  ),
  all(
    recovered_rows$reviewed_type_editions[1:3] ==
      "2019;2021;2022;2023;2024;2025;2026"
  ),
  recovered_rows$reviewed_type_editions[4] == "2021;2022;2023;2024;2025;2026",
  all(is.na(recovered_rows$valid_values)),
  all(is.na(recovered_rows$valid_pattern)),
  all(is.na(recovered_rows$validity_editions)),
  all(!is.na(recovered_rows$evidence)),
  all(!is.na(recovered_rows$reviewer))
)

recovered_seed <- readr::read_delim(
  here::here("data", "portal", "v1", "dict_portal_v1.csv"),
  delim = ";",
  col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE
)
recovered_registry <- build_pemob_question_registry(
  real_codebook,
  recovered_seed,
  recovered_review
)
recovered_panel <- read_pemob_history(
  here::here("data", "harmonized", "pemob_harmonizada_2025.csv")
)
recovered_long <- build_pemob_long(
  recovered_panel,
  "municipal",
  registry = recovered_registry
)
cycle_metadata <- recovered_long[recovered_long$code_variable == "1.6.1.G", ]
stopifnot(
  all(is.na(cycle_metadata$value_type[cycle_metadata$year == 2020])),
  all(is.na(cycle_metadata$unit[cycle_metadata$year == 2020])),
  all(cycle_metadata$value_type[cycle_metadata$year == 2021] == "numeric"),
  all(cycle_metadata$unit[cycle_metadata$year == 2021] == "km")
)

future_panel <- recovered_panel[recovered_panel$year == 2021, ]
future_panel$year <- 2027L
future_long <- build_pemob_long(
  future_panel,
  "municipal",
  registry = recovered_registry
)
future_metadata <- future_long[
  future_long$code_variable %in% recovered_codes,
]
stopifnot(
  nrow(future_metadata) > 0L,
  all(is.na(future_metadata$value_type)),
  all(is.na(future_metadata$unit))
)

reviewed_2026 <- recovered_review[!is.na(recovered_review$value_type), ]
for (i in seq_len(nrow(reviewed_2026))) {
  item <- reviewed_2026[i, ]
  wording <- real_codebook[
    real_codebook$level == item$level &
      real_codebook$code_variable == item$code_variable &
      real_codebook$year %in% c(2025, 2026),
  ]
  stopifnot(nrow(wording) == 2L, length(unique(wording$question_text)) == 1L)
  panel <- read_pemob_history(here::here(
    "data",
    "harmonized",
    if (item$level == "municipal") {
      "pemob_harmonizada_2026.csv"
    } else {
      "pemob_metro_harmonizada_2026.csv"
    }
  ))
  panel <- panel[panel$year == 2026, ]
  long <- build_pemob_long(panel, item$level, registry = recovered_registry)
  metadata <- long[long$code_variable == item$code_variable, ]
  stopifnot(nrow(metadata) > 0L, all(metadata$value_type == item$value_type))
  if (!is.na(item$unit)) {
    stopifnot(all(metadata$unit == item$unit))
  } else {
    stopifnot(all(is.na(metadata$unit)))
  }
}
