# Loads the project functions for every test file (testthat sources helper-*.R).
source(testthat::test_path("..", "..", "R", "data.R"))
source(testthat::test_path("..", "..", "R", "stats.R"))
mini_csv <- testthat::test_path("fixtures", "mini_ab.csv")
