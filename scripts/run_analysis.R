# Full analysis: SRM check, conversion test, CIs, power/MDE, Holm, figures.
# Usage (from the project root, after scripts/download_data.R):
#   Rscript scripts/run_analysis.R
# Writes results/summary.csv, results/by_day.csv and figures/*.png.

source("R/data.R")
source("R/stats.R")

alpha <- 0.05
power_target <- 0.80
# Assumption, not from the data: the smallest absolute lift that would justify
# the change. The data owner must confirm this number before a decision.
min_worthwhile_lift <- 0.0025

ab <- load_ab_data(file.path("data", "raw", "marketing_AB.csv"))
t_grp <- ab[ab$group == "treatment", ]
c_grp <- ab[ab$group == "control", ]
n_t <- nrow(t_grp)
n_c <- nrow(c_grp)
x_t <- sum(t_grp$converted)
x_c <- sum(c_grp$converted)

# 1. Sample ratio mismatch. The planned split is not documented in the source,
#    so the 50/50 test is the default check and the observed share is reported.
srm <- srm_test(n_control = n_c, n_treatment = n_t, expected_share_treatment = 0.5)

# 2. Primary metric: conversion (the only outcome in this dataset).
#    retention_1 and retention_7 are not in this dataset (see README).
res <- two_prop_test(x_t, n_t, x_c, n_c)
boot <- bootstrap_diff_ci(t_grp$converted, c_grp$converted, B = 2000, seed = 2026)

# 3. Power and MDE at the observed control rate and observed group sizes.
mde_abs <- mde_two_prop(res$p_control, n_c, n_t, alpha = alpha, power = power_target)
power_at_min_lift <- power_two_prop(res$p_control, res$p_control + min_worthwhile_lift,
                                    n_c, n_t, alpha = alpha)

# 4. Exposure check: total ads is measured after assignment, so it is not a
#    covariate balance test. In this data the arm means are almost identical,
#    so it does not show what the control group was exposed to (flagged in the memo).
mean_ads_t <- mean(t_grp$total_ads)
mean_ads_c <- mean(c_grp$total_ads)

# 5. Exploratory split by "most ads day" (7 tests). Holm adjusts the family
#    {overall, 7 day tests}. The day variable is post-assignment: descriptive only.
by_day <- dplyr::bind_rows(lapply(sort(unique(ab$most_ads_day)), function(d) {
  s <- ab[ab$most_ads_day == d, ]
  tt <- s[s$group == "treatment", ]
  cc <- s[s$group == "control", ]
  r <- if (nrow(tt) > 0 && nrow(cc) > 0 && sum(cc$converted) > 0 && sum(tt$converted) > 0) {
    two_prop_test(sum(tt$converted), nrow(tt), sum(cc$converted), nrow(cc))
  } else {
    NULL
  }
  data.frame(day = d, n_treatment = nrow(tt), n_control = nrow(cc),
             p_treatment = if (nrow(tt)) mean(tt$converted) else NA_real_,
             p_control = if (nrow(cc)) mean(cc$converted) else NA_real_,
             diff = if (is.null(r)) NA_real_ else r$diff,
             ci_low = if (is.null(r)) NA_real_ else r$ci_low,
             ci_high = if (is.null(r)) NA_real_ else r$ci_high,
             p_value = if (is.null(r)) NA_real_ else r$p_value)
}))
family_p <- c(overall = res$p_value, by_day$p_value)
family_p[is.na(family_p)] <- 1
holm_p <- holm_adjust(family_p)
by_day$p_holm <- holm_p[-1]

overall_holm <- unname(holm_p["overall"])

summary_tbl <- data.frame(
  key = c("n_control", "n_treatment", "share_treatment", "srm_chi_sq", "srm_p_value",
          "x_control", "x_treatment", "p_control", "p_treatment", "diff", "ci_low_wald",
          "ci_high_wald", "ci_low_boot", "ci_high_boot", "boot_B", "p_value",
          "p_value_holm_family", "relative_lift", "mde_abs_80pct", "mde_rel_80pct",
          "power_at_min_worthwhile_lift", "min_worthwhile_lift", "mean_total_ads_control",
          "mean_total_ads_treatment", "alpha"),
  value = c(n_c, n_t, srm$observed_share_treatment, srm$chi_sq, srm$p_value,
            x_c, x_t, res$p_control, res$p_treatment, res$diff, res$ci_low,
            res$ci_high, boot$ci_low, boot$ci_high, boot$B, res$p_value,
            overall_holm, res$relative_lift, mde_abs, mde_abs / res$p_control,
            power_at_min_lift, min_worthwhile_lift, mean_ads_c, mean_ads_t, alpha)
)

dir.create("results", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)
readr::write_csv(summary_tbl, file.path("results", "summary.csv"))
readr::write_csv(by_day, file.path("results", "by_day.csv"))

# Figure 1: conversion rate by arm. Bars are observed rates; error bars are
# per-arm 95% binomial intervals. The difference and its CI go in the subtitle.
p_label <- if (res$p_value < 0.001) "p < 0.001" else sprintf("p = %.3f", res$p_value)
rate_df <- data.frame(
  group = c("control (PSA)", "treatment (ad)"),
  rate = c(res$p_control, res$p_treatment),
  se = c(sqrt(res$p_control * (1 - res$p_control) / n_c),
         sqrt(res$p_treatment * (1 - res$p_treatment) / n_t))
)
fig1 <- ggplot2::ggplot(rate_df, ggplot2::aes(x = group, y = rate)) +
  ggplot2::geom_col(fill = "#4C72B0", width = 0.55) +
  ggplot2::geom_errorbar(ggplot2::aes(ymin = rate - 1.96 * se, ymax = rate + 1.96 * se),
                         width = 0.15) +
  ggplot2::scale_y_continuous(labels = function(x) paste0(round(100 * x, 1), "%")) +
  ggplot2::labs(
    title = "Conversion rate by arm",
    subtitle = sprintf("Difference %+.2f pp (95%% CI %+.2f to %+.2f pp), %s",
                       100 * res$diff, 100 * res$ci_low, 100 * res$ci_high, p_label),
    x = NULL, y = "Conversion rate",
    caption = "Error bars: 95% binomial intervals per arm. Source: Kaggle faviovaz, CC0."
  ) +
  ggplot2::theme_minimal(base_size = 11)
ggplot2::ggsave(file.path("figures", "conversion_by_group.png"), fig1, width = 6.5, height = 4.2, dpi = 150)

# Figure 2: difference by day (exploratory), with the practical threshold line.
fig2 <- ggplot2::ggplot(by_day, ggplot2::aes(x = day, y = 100 * diff)) +
  ggplot2::geom_hline(yintercept = 100 * min_worthwhile_lift, linetype = "dashed", colour = "grey40") +
  ggplot2::geom_hline(yintercept = 0, colour = "grey70") +
  ggplot2::geom_pointrange(ggplot2::aes(ymin = 100 * ci_low, ymax = 100 * ci_high), colour = "#4C72B0") +
  ggplot2::labs(
    title = "Lift by day of most ad exposure (exploratory)",
    subtitle = "Dashed: assumed minimum worthwhile lift (0.25 pp). Exploratory only.",
    x = NULL, y = "Difference (pp), treatment minus control"
  ) +
  ggplot2::theme_minimal(base_size = 11)
ggplot2::ggsave(file.path("figures", "lift_by_day.png"), fig2, width = 6.5, height = 4.2, dpi = 150)

cat(sprintf("n control %d, treatment %d (treatment share %.2f%%)\n", n_c, n_t, 100 * srm$observed_share_treatment))
cat(sprintf("SRM vs 50/50: chi-sq %.1f, df %d, p %.3g\n", srm$chi_sq, srm$df, srm$p_value))
cat(sprintf("conversion control %.4f, treatment %.4f, diff %+.4f\n", res$p_control, res$p_treatment, res$diff))
cat(sprintf("Wald 95%% CI [%+.4f, %+.4f]; bootstrap (B=%d) [%+.4f, %+.4f]\n",
            res$ci_low, res$ci_high, boot$B, boot$ci_low, boot$ci_high))
cat(sprintf("p-value %.3g; Holm-adjusted (family of %d) %.3g\n", res$p_value, length(family_p), overall_holm))
cat(sprintf("relative lift %.1f%%\n", 100 * res$relative_lift))
cat(sprintf("MDE at 80%% power: %+.4f abs (%.1f%% relative); power at min worthwhile lift %.3f\n",
            mde_abs, 100 * mde_abs / res$p_control, power_at_min_lift))
cat("Results written to results/ and figures/\n")
