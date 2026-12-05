# Loading and validating the A/B test table.
#
# Raw columns (Kaggle "marketing A/B testing" CSV):
#   X (row index, dropped), user id, test group ("ad" or "psa"), converted (TRUE/FALSE),
#   total ads, most ads day, most ads hour.
# Mapping used here: "ad" = treatment (users shown the ad), "psa" = control
# (users shown a public service announcement instead of the ad).

ab_required_columns <- c("user id", "test group", "converted", "total ads",
                         "most ads day", "most ads hour")

#' Load and validate the A/B table
#'
#' @param path Path to the raw CSV (see scripts/download_data.R).
#' @return A tibble with columns user_id, group (treatment/control), converted (logical),
#'   total_ads, most_ads_day, most_ads_hour.
#' @export
load_ab_data <- function(path) {
  if (!file.exists(path)) {
    stop("Data file not found: ", path, ". Run scripts/download_data.R first.", call. = FALSE)
  }
  raw <- readr::read_csv(path, col_types = readr::cols(.default = readr::col_guess()),
                         show_col_types = FALSE, progress = FALSE, name_repair = "unique_quiet")
  validate_ab_schema(raw)
  ab <- tibble::tibble(
    user_id = as.character(raw[["user id"]]),
    group = ifelse(raw[["test group"]] == "ad", "treatment",
                   ifelse(raw[["test group"]] == "psa", "control", NA_character_)),
    converted = as.logical(raw[["converted"]]),
    total_ads = as.numeric(raw[["total ads"]]),
    most_ads_day = as.character(raw[["most ads day"]]),
    most_ads_hour = as.integer(raw[["most ads hour"]])
  )
  validate_ab_values(ab)
  ab
}

#' Check that the required columns exist
#' @keywords internal
validate_ab_schema <- function(raw) {
  missing_cols <- setdiff(ab_required_columns, names(raw))
  if (length(missing_cols) > 0) {
    stop("Missing columns: ", paste(missing_cols, collapse = ", "), call. = FALSE)
  }
  invisible(TRUE)
}

#' Check row-level values; stops on the first violated rule
#' @keywords internal
validate_ab_values <- function(ab) {
  if (anyNA(ab$user_id) || anyDuplicated(ab$user_id) > 0) {
    stop("user id must be present and unique (one row per user).", call. = FALSE)
  }
  if (!all(ab$group %in% c("treatment", "control"))) {
    stop("test group must be 'ad' or 'psa'.", call. = FALSE)
  }
  if (anyNA(ab$converted)) {
    stop("converted must be TRUE/FALSE with no missing values.", call. = FALSE)
  }
  if (anyNA(ab$total_ads) || any(ab$total_ads < 0)) {
    stop("total ads must be non-negative with no missing values.", call. = FALSE)
  }
  if (!all(ab$most_ads_hour %in% 0:23)) {
    stop("most ads hour must be in 0..23.", call. = FALSE)
  }
  invisible(TRUE)
}
