test_that("Holm adjustment matches the hand calculation", {
  # sorted: 0.01, 0.03, 0.04 -> x3, x2, x1 = 0.03, 0.06, 0.04 -> cummax 0.03, 0.06, 0.06
  expect_equal(holm_adjust(c(0.01, 0.04, 0.03)), c(0.03, 0.06, 0.06))
})

test_that("Holm adjusted p-values are capped at 1 and never below the raw p", {
  p <- c(0.2, 0.001, 0.5, 0.04)
  adj <- holm_adjust(p)
  expect_true(all(adj >= p))
  expect_true(all(adj <= 1))
})
