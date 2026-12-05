test_that("Wald CI matches a hand calculation (50/100 vs 30/100)", {
  # diff 0.2, SE_unpooled = sqrt(0.25/100 + 0.21/100) = 0.0678233
  # 95% CI = 0.2 +/- 1.959964 * 0.0678233
  out <- two_prop_test(50, 100, 30, 100)
  expect_equal(out$diff, 0.2)
  expect_equal(out$ci_low, 0.0670687, tolerance = 1e-5)
  expect_equal(out$ci_high, 0.3329313, tolerance = 1e-6)
  expect_equal(out$relative_lift, 0.2 / 0.3, tolerance = 1e-12)
})

test_that("pooled z-test p-value matches prop.test without continuity correction", {
  out <- two_prop_test(50, 100, 30, 100)
  ref <- stats::prop.test(c(50, 30), c(100, 100), correct = FALSE)$p.value
  expect_equal(out$p_value, ref, tolerance = 1e-8)
  expect_equal(out$p_value, 0.00389242, tolerance = 1e-6)
  # z = 0.2 / sqrt(0.4 * 0.6 * 0.02) = 2.8868
})

test_that("bootstrap CI is reproducible, brackets the estimate and agrees with Wald", {
  set.seed(10)
  xt <- stats::rbinom(20000, 1, 0.05)
  xc <- stats::rbinom(20000, 1, 0.04)
  b1 <- bootstrap_diff_ci(xt, xc, B = 1000, seed = 1)
  b2 <- bootstrap_diff_ci(xt, xc, B = 1000, seed = 1)
  expect_equal(b1$ci_low, b2$ci_low)
  wald <- two_prop_test(sum(xt), length(xt), sum(xc), length(xc))
  expect_true(b1$ci_low < wald$diff && wald$diff < b1$ci_high)
  expect_lt(abs(b1$ci_low - wald$ci_low), 0.001)
  expect_lt(abs(b1$ci_high - wald$ci_high), 0.001)
})
