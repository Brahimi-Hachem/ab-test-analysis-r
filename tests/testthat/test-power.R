test_that("power matches pwr directly and hits the textbook value", {
  # Cohen (1988): h = 0.2 needs about 392 per group for 80% power at alpha 0.05
  p1 <- 0.5
  p2 <- sin(asin(sqrt(p1)) - 0.1)^2 # so that Cohen's h = 0.2
  expect_equal(pwr::ES.h(p1, p2), 0.2, tolerance = 1e-10)
  mine <- power_two_prop(p1, p2, 392.4, 392.4)
  direct <- pwr::pwr.2p2n.test(h = 0.2, n1 = 392.4, n2 = 392.4, sig.level = 0.05)$power
  expect_equal(mine, direct, tolerance = 1e-10)
  expect_equal(mine, 0.80, tolerance = 0.01)
})

test_that("power at the MDE is the target power", {
  mde <- mde_two_prop(p_control = 0.0179, n_control = 23524, n_treatment = 564577,
                      alpha = 0.05, power = 0.8)
  expect_gt(mde, 0)
  pw <- power_two_prop(0.0179, 0.0179 + mde, 23524, 564577)
  expect_equal(pw, 0.8, tolerance = 1e-4)
})

test_that("power grows with sample size and equals alpha when there is no effect", {
  expect_gt(power_two_prop(0.1, 0.12, 2000, 2000), power_two_prop(0.1, 0.12, 200, 200))
  expect_equal(power_two_prop(0.1, 0.1, 5000, 5000), 0.05, tolerance = 1e-3)
})
