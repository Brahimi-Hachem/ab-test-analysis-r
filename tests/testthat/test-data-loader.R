test_that("loader returns the expected schema and types on the fixture", {
  ab <- load_ab_data(mini_csv)
  expect_s3_class(ab, "tbl_df")
  expect_named(ab, c("user_id", "group", "converted", "total_ads",
                     "most_ads_day", "most_ads_hour"))
  expect_type(ab$user_id, "character")
  expect_type(ab$converted, "logical")
  expect_type(ab$total_ads, "double")
  expect_type(ab$most_ads_hour, "integer")
  expect_equal(nrow(ab), 5)
})

test_that("ad maps to treatment and psa maps to control", {
  ab <- load_ab_data(mini_csv)
  expect_equal(ab$group, c("treatment", "treatment", "control", "control", "treatment"))
  expect_equal(sum(ab$group == "treatment"), 3)
  expect_equal(sum(ab$converted), 2)
})

test_that("a missing required column stops with a clear message", {
  bad <- tempfile(fileext = ".csv")
  on.exit(unlink(bad))
  df <- read.csv(mini_csv, check.names = FALSE)
  df[["converted"]] <- NULL
  write.csv(df, bad, row.names = FALSE)
  expect_error(load_ab_data(bad), "Missing columns: converted")
})

test_that("duplicate user ids and unknown groups are rejected", {
  dup <- tempfile(fileext = ".csv")
  on.exit(unlink(dup))
  df <- read.csv(mini_csv, check.names = FALSE)
  df[["user id"]][2] <- df[["user id"]][1]
  write.csv(df, dup, row.names = FALSE)
  expect_error(load_ab_data(dup), "unique")

  grp <- tempfile(fileext = ".csv")
  on.exit(unlink(grp), add = TRUE)
  df <- read.csv(mini_csv, check.names = FALSE)
  df[["test group"]][1] <- "holdout"
  write.csv(df, grp, row.names = FALSE)
  expect_error(load_ab_data(grp), "'ad' or 'psa'")
})

test_that("real data, when downloaded, has the documented size and split", {
  path <- file.path("..", "..", "data", "raw", "marketing_AB.csv")
  skip_if_not(file.exists(path), "raw data not downloaded (run scripts/download_data.R)")
  ab <- load_ab_data(path)
  expect_equal(nrow(ab), 588101)
  expect_equal(sum(ab$group == "control"), 23524)
  expect_equal(sum(ab$group == "treatment"), 564577)
})
