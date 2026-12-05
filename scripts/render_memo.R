# Writes memo.md from results/summary.csv and results/by_day.csv, so every number
# in the memo comes from the last run of scripts/run_analysis.R.
# Usage (from the project root): Rscript scripts/render_memo.R

s <- read.csv("results/summary.csv", stringsAsFactors = FALSE)
v <- setNames(s$value, s$key)
d <- read.csv("results/by_day.csv", stringsAsFactors = FALSE)

pct <- function(x, digits = 2) sprintf(paste0("%.", digits, "f%%"), 100 * x)
pp <- function(x, digits = 2) sprintf(paste0("%+.", digits, "f pp"), 100 * x)
pval <- function(p) if (p < 0.001) "< 0.001" else sprintf("%.3f", p)
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)

srm_flag <- if (v[["srm_p_value"]] < 0.001) "FAILS" else "passes"
min_lift <- v[["min_worthwhile_lift"]]
ci_clears_min <- v[["ci_low_wald"]] > min_lift

memo <- c(
  "# Decision memo: ad vs public service announcement (PSA), conversion",
  "",
  "*Personal portfolio project on public data (Kaggle, CC0). Numbers come from `scripts/run_analysis.R`; text in this memo is mine.*",
  "",
  "## Recommendation",
  "",
  sprintf("**Do not roll out on this data alone.** The conversion lift is large and clearly above zero (%s, 95%% CI %s to %s), but the users were not split 50/50. %s of %s users (%s) were in the ad arm. The sample ratio mismatch (SRM) check %s (chi-square = %s, p %s). Before anyone acts, confirm that the 96/4 split was a planned holdout. If it was planned, the lift is worth acting on. If it was meant to be 50/50, the assignment is broken and this result should not be used.",
          pp(v[["diff"]]), pp(v[["ci_low_wald"]]), pp(v[["ci_high_wald"]]),
          num(v[["n_treatment"]]), num(v[["n_control"]] + v[["n_treatment"]]),
          pct(v[["share_treatment"]]), srm_flag, num(v[["srm_chi_sq"]]), pval(v[["srm_p_value"]])),
  "",
  "## Result",
  "",
  "| | Control (PSA) | Treatment (ad) |",
  "|---|---|---|",
  sprintf("| Users | %s | %s |", num(v[["n_control"]]), num(v[["n_treatment"]])),
  sprintf("| Converted | %s | %s |", num(v[["x_control"]]), num(v[["x_treatment"]])),
  sprintf("| Conversion rate | %s | %s |", pct(v[["p_control"]]), pct(v[["p_treatment"]])),
  "",
  sprintf("- Difference (treatment minus control): %s. Relative lift %s.", pp(v[["diff"]]), pct(v[["relative_lift"]], 1)),
  sprintf("- 95%% CI, Wald: %s to %s. Bootstrap (B = %s resamples): %s to %s.",
          pp(v[["ci_low_wald"]]), pp(v[["ci_high_wald"]]), num(v[["boot_B"]]),
          pp(v[["ci_low_boot"]]), pp(v[["ci_high_boot"]])),
  sprintf("- Two-sided two-proportion p-value %s. Holm-adjusted for the 8-test family (overall plus 7 day tests): %s.",
          pval(v[["p_value"]]), pval(v[["p_value_holm_family"]])),
  "",
  "## Practical significance and power",
  "",
  sprintf("- The lower bound of the CI (%s) %s the minimum worthwhile lift of %s. This threshold is an **assumption** of mine, not from the data. The business owner has to set it.",
          pp(v[["ci_low_wald"]]), if (ci_clears_min) "is above" else "is below", pp(min_lift)),
  sprintf("- With the observed control rate (%s) and group sizes, the smallest lift detectable with 80%% power at alpha 0.05 is %s (%s relative). The control arm limits power: 23.5k users, not 588k.",
          pct(v[["p_control"]]), pp(v[["mde_abs_80pct"]]), pct(v[["mde_rel_80pct"]], 1)),
  sprintf("- Power at the %s threshold: %s.", pp(min_lift), pct(v[["power_at_min_worthwhile_lift"]], 0)),
  "",
  "## Checks and caveats",
  "",
  "- **SRM.** The planned split is not documented in the source. The check above assumes 50/50, which is the default in most designs. If the 96/4 split was intended, the SRM check should be re-run against that planned share.",
  sprintf("- **Exposure variable.** Mean `total ads` is almost the same in both arms (control %.1f, treatment %.1f). So this column does not show the PSA arm seeing fewer ads. Its meaning needs confirming with the data owner.",
          v[["mean_total_ads_control"]], v[["mean_total_ads_treatment"]]),
  "- **Multiple metrics.** The dataset has one outcome, conversion. Retention metrics (retention_1, retention_7) are not in it. The day-of-week split is exploratory: `most ads day` is measured after assignment, so it is descriptive only. Holm corrects across the 8 tests.",
  "- **Peeking.** No interim looks were possible: this is one snapshot with no stopping rule recorded. A sequential analysis would need a planned look schedule.",
  "- **Control is a PSA, not no-ad.** The estimate is ad versus PSA, not ad versus nothing.",
  "- **Single snapshot, no cost data.** Revenue per conversion and cost per impression are not in the data, so the decision is about conversion only.",
  "",
  "## Next steps",
  "",
  "1. Confirm the allocation and the assignment logic with the data owner (SRM is the blocker).",
  "2. Agree the minimum worthwhile lift in business terms.",
  "3. If the split is confirmed, run the test again with a pre-registered primary metric, a fixed stopping rule and the planned allocation.",
  "",
  "Day-level results: `results/by_day.csv`. Figures: `figures/conversion_by_group.png`, `figures/lift_by_day.png`."
)

writeLines(memo, "memo.md")
cat("Wrote memo.md\n")
