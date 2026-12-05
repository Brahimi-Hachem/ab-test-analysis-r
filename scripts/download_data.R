# Download the public A/B dataset into data/raw/ and check its checksums.
# Usage (from the project root): Rscript scripts/download_data.R
#
# Source: Kaggle, "Marketing A/B testing" by faviovaz
#   https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing
# Licence on the source page: CC0: Public Domain (checked 2026-12-05).
# The raw CSV is not committed to git (data/raw/ is in .gitignore).

url <- "https://www.kaggle.com/api/v1/datasets/download/faviovaz/marketing-ab-testing"
expected_zip_sha256 <- "669e02e4c032d8378f59b73a1dbc52e5d0c396286d787de62570cda0b1d977f0"
expected_csv_sha256 <- "de6ce8def1a6559e9e5ab364fce07cfe2e84f02dd407c3586eea55743c7e17f2"

raw_dir <- file.path("data", "raw")
dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
zip_path <- file.path(raw_dir, "marketing-ab-testing.zip")
csv_path <- file.path(raw_dir, "marketing_AB.csv")

sha256 <- function(path) unname(tools::sha256sum(path))

if (!file.exists(csv_path) || sha256(csv_path) != expected_csv_sha256) {
  message("Downloading dataset zip ...")
  utils::download.file(url, zip_path, mode = "wb", quiet = TRUE)
  if (sha256(zip_path) != expected_zip_sha256) {
    stop("Zip checksum mismatch. Download manually from the source page and re-run.", call. = FALSE)
  }
  utils::unzip(zip_path, files = "marketing_AB.csv", exdir = raw_dir, overwrite = TRUE)
  unlink(zip_path)
}

if (sha256(csv_path) != expected_csv_sha256) {
  stop("CSV checksum mismatch for ", csv_path, call. = FALSE)
}
message("OK: ", csv_path, " (SHA-256 matches)")
