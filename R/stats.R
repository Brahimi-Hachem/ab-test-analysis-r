# Statistical functions for a two-arm A/B test on a binary outcome.
# All proportions are on the 0-1 scale. Differences are treatment minus control.

#' Sample ratio mismatch (SRM) check
#'
#' Chi-square goodness-of-fit test of the observed group sizes against the
#' planned allocation. A small p-value means the split is not the one the
#' design promised, which usually points to a logging or assignment bug.
#'
#' @param n_control,n_treatment Observed group sizes.
#' @param expected_share_treatment Planned share of users in treatment (default 0.5).
#' @return A list with chi_sq, df, p_value, observed_share_treatment.
srm_test <- function(n_control, n_treatment, expected_share_treatment = 0.5) {
  stopifnot(n_control >= 0, n_treatment >= 0, n_control + n_treatment > 0,
            expected_share_treatment > 0, expected_share_treatment < 1)
  observed <- c(control = n_control, treatment = n_treatment)
  expected_p <- c(1 - expected_share_treatment, expected_share_treatment)
  test <- stats::chisq.test(x = observed, p = expected_p)
  list(
    chi_sq = unname(test$statistic),
    df = unname(test$parameter),
    p_value = unname(test$p.value),
    observed_share_treatment = n_treatment / (n_control + n_treatment)
  )
}

#' Two-proportion comparison with a Wald confidence interval
#'
#' The CI uses the unpooled standard error (the usual choice for an interval).
#' The p-value uses the pooled standard error (the textbook z-test under H0).
#'
#' @return A list: p_control, p_treatment, diff, ci_low, ci_high, p_value,
#'   relative_lift (diff / p_control).
two_prop_test <- function(x_treatment, n_treatment, x_control, n_control, level = 0.95) {
  stopifnot(n_treatment > 0, n_control > 0,
            x_treatment >= 0, x_treatment <= n_treatment,
            x_control >= 0, x_control <= n_control)
  p_t <- x_treatment / n_treatment
  p_c <- x_control / n_control
  diff <- p_t - p_c
  se_unpooled <- sqrt(p_t * (1 - p_t) / n_treatment + p_c * (1 - p_c) / n_control)
  z_crit <- stats::qnorm(1 - (1 - level) / 2)
  p_pool <- (x_treatment + x_control) / (n_treatment + n_control)
  se_pooled <- sqrt(p_pool * (1 - p_pool) * (1 / n_treatment + 1 / n_control))
  z_stat <- diff / se_pooled
  list(
    p_control = p_c,
    p_treatment = p_t,
    diff = diff,
    ci_low = diff - z_crit * se_unpooled,
    ci_high = diff + z_crit * se_unpooled,
    p_value = 2 * stats::pnorm(-abs(z_stat)),
    relative_lift = diff / p_c
  )
}

#' Nonparametric bootstrap CI for the difference in proportions
#'
#' Resamples each group with replacement B times (literal bootstrap, no
#' distributional shortcut) and takes percentile limits.
#'
#' @param converted_treatment,converted_control Logical or 0/1 vectors, one per user.
#' @return A list with ci_low, ci_high, boot_se, and the number of resamples B.
bootstrap_diff_ci <- function(converted_treatment, converted_control, B = 2000,
                              level = 0.95, seed = 2026) {
  xt <- as.numeric(converted_treatment)
  xc <- as.numeric(converted_control)
  set.seed(seed)
  diffs <- vapply(seq_len(B), function(b) {
    mean(xt[sample.int(length(xt), replace = TRUE)]) -
      mean(xc[sample.int(length(xc), replace = TRUE)])
  }, numeric(1))
  alpha <- 1 - level
  list(
    ci_low = unname(stats::quantile(diffs, alpha / 2)),
    ci_high = unname(stats::quantile(diffs, 1 - alpha / 2)),
    boot_se = stats::sd(diffs),
    B = B
  )
}

#' Power of a two-sided two-proportion test (unequal group sizes allowed)
#'
#' Uses the arcsine (Cohen's h) approximation from the pwr package.
#' @return Power between 0 and 1.
power_two_prop <- function(p_control, p_treatment, n_control, n_treatment, alpha = 0.05) {
  h <- pwr::ES.h(p_treatment, p_control)
  pwr::pwr.2p2n.test(h = h, n1 = as.numeric(n_treatment), n2 = as.numeric(n_control),
                     sig.level = alpha, power = NULL)$power
}

#' Minimum detectable effect (absolute difference) for a given design
#'
#' Finds the treatment rate, above the control rate, at which the power equals
#' `power`, for fixed group sizes and alpha. Returns the absolute difference.
#' Assumes the control rate is known (taken from the data).
mde_two_prop <- function(p_control, n_control, n_treatment, alpha = 0.05, power = 0.8) {
  f <- function(p_t) power_two_prop(p_control, p_t, n_control, n_treatment, alpha) - power
  root <- stats::uniroot(f, interval = c(p_control + 1e-9, 0.999), tol = 1e-10)
  root$root - p_control
}

#' Holm step-down adjustment for a family of p-values
#' @return Adjusted p-values in the original order.
holm_adjust <- function(p_values) {
  stats::p.adjust(p_values, method = "holm")
}
