# Decision memo: ad vs public service announcement (PSA), conversion

*Personal portfolio project on public data (Kaggle, CC0). Numbers come from `scripts/run_analysis.R`; text in this memo is mine.*

## Recommendation

**Do not roll out on this data alone.** The conversion lift is large and clearly above zero (+0.77 pp, 95% CI +0.60 pp to +0.94 pp), but the users were not split 50/50. 564,577 of 588,101 users (96.00%) were in the ad arm. The sample ratio mismatch (SRM) check FAILS (chi-square = 497,769, p < 0.001). Before anyone acts, confirm that the 96/4 split was a planned holdout. If it was planned, the lift is worth acting on. If it was meant to be 50/50, the assignment is broken and this result should not be used.

## Result

| | Control (PSA) | Treatment (ad) |
|---|---|---|
| Users | 23,524 | 564,577 |
| Converted | 420 | 14,423 |
| Conversion rate | 1.79% | 2.55% |

- Difference (treatment minus control): +0.77 pp. Relative lift 43.1%.
- 95% CI, Wald: +0.60 pp to +0.94 pp. Bootstrap (B = 2,000 resamples): +0.60 pp to +0.93 pp.
- Two-sided two-proportion p-value < 0.001. Holm-adjusted for the 8-test family (overall plus 7 day tests): < 0.001.

## Practical significance and power

- The lower bound of the CI (+0.60 pp) is above the minimum worthwhile lift of +0.25 pp. This threshold is an **assumption** of mine, not from the data. The business owner has to set it.
- With the observed control rate (1.79%) and group sizes, the smallest lift detectable with 80% power at alpha 0.05 is +0.26 pp (14.3% relative). The control arm limits power: 23.5k users, not 588k.
- Power at the +0.25 pp threshold: 78%.

## Checks and caveats

- **SRM.** The planned split is not documented in the source. The check above assumes 50/50, which is the default in most designs. If the 96/4 split was intended, the SRM check should be re-run against that planned share.
- **Exposure variable.** Mean `total ads` is almost the same in both arms (control 24.8, treatment 24.8). So this column does not show the PSA arm seeing fewer ads. Its meaning needs confirming with the data owner.
- **Multiple metrics.** The dataset has one outcome, conversion. Retention metrics (retention_1, retention_7) are not in it. The day-of-week split is exploratory: `most ads day` is measured after assignment, so it is descriptive only. Holm corrects across the 8 tests.
- **Peeking.** No interim looks were possible: this is one snapshot with no stopping rule recorded. A sequential analysis would need a planned look schedule.
- **Control is a PSA, not no-ad.** The estimate is ad versus PSA, not ad versus nothing.
- **Single snapshot, no cost data.** Revenue per conversion and cost per impression are not in the data, so the decision is about conversion only.

## Next steps

1. Confirm the allocation and the assignment logic with the data owner (SRM is the blocker).
2. Agree the minimum worthwhile lift in business terms.
3. If the split is confirmed, run the test again with a pre-registered primary metric, a fixed stopping rule and the planned allocation.

Day-level results: `results/by_day.csv`. Figures: `figures/conversion_by_group.png`, `figures/lift_by_day.png`.
