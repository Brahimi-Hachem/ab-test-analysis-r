test_that("an exact 50/50 split passes the SRM check", {
  out <- srm_test(1000, 1000)
  expect_equal(out$chi_sq, 0)
  expect_equal(out$p_value, 1)
  expect_equal(out$observed_share_treatment, 0.5)
})

test_that("a 550/450 split against 50/50 matches the hand-computed chi-square", {
  # chi-sq = (550-500)^2/500 + (450-500)^2/500 = 10, df = 1
  out <- srm_test(n_control = 450, n_treatment = 550)
  expect_equal(out$chi_sq, 10)
  expect_equal(out$df, 1)
  expect_equal(out$p_value, stats::pchisq(10, df = 1, lower.tail = FALSE), tolerance = 1e-10)
  expect_equal(out$p_value, 0.001565402258, tolerance = 1e-8)
})

test_that("a planned 90/10 allocation is respected when given", {
  out <- srm_test(n_control = 900, n_treatment = 100, expected_share_treatment = 0.1)
  expect_equal(out$chi_sq, 0)
  expect_equal(out$p_value, 1)
})
