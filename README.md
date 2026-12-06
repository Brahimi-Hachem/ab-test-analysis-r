# ab-test-analysis-r

[![CI](https://github.com/Brahimi-Hachem/ab-test-analysis-r/actions/workflows/ci.yml/badge.svg)](https://github.com/Brahimi-Hachem/ab-test-analysis-r/actions)

A/B test analysed in R: sample ratio mismatch check, two-proportion test, Wald and bootstrap confidence intervals, power and minimum detectable effect, Holm adjustment, and a one-page decision memo. Personal project on public data.

The questions this analysis answers before reading the p-value: did randomisation work, is the effect large enough to matter, and was the test powered to detect it.

## Problem
A test can show a clear p-value and still be the wrong basis for a decision. Three things come first: did the randomisation work (SRM), is the effect big enough to matter (CI against a practical threshold), and could the test detect the effect you care about (power)?

The question here: is showing an ad to users better than showing them a public service announcement (PSA) at converting them, how large is the gain, and can the result be trusted enough to act on?

## Data
- Source: Kaggle, "Marketing A/B testing" by faviovaz. https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing
- Licence: CC0: Public Domain, as stated on the source page (checked 2026-12-05).
- Size: 588,101 users, one row per user. Columns: user id, test group (`ad` or `psa`), converted (TRUE/FALSE), total ads, most ads day, most ads hour. No date range in the source.
- Raw data is not committed. `scripts/download_data.R` fetches it and checks the SHA-256 of the zip and the CSV (`de6ce8de...7e17f2`).

**Why this dataset.** I started with the Cookie Cats mobile-game A/B test, which has user retention. Its Kaggle copy lists the licence as "Unknown", so I could not redistribute it or confirm reuse. I switched to a dataset whose licence is CC0. The trade-off: this one has one outcome, conversion, not retention_1 and retention_7. The statistics are the same; the metric is different.

## Approach
- **Design check (SRM).** Chi-square goodness-of-fit of group sizes against the planned split. The source does not record the planned split, so the default check is 50/50 and the observed split is reported.
- **Primary test.** Two-proportion comparison, treatment minus control. Wald 95% CI with the unpooled standard error; two-sided p-value from the pooled z-test (same as `prop.test(correct = FALSE)`).
- **Bootstrap.** Literal nonparametric bootstrap, 2,000 resamples per arm, seed 2026, percentile interval.
- **Power and MDE.** Two-sided test, alpha 0.05, 80% power, with the observed control rate and group sizes. Uses `pwr::pwr.2p2n.test` (Cohen's h approximation).
- **Practical significance.** The minimum worthwhile lift is an **assumption** I set at 0.25 pp. It is a placeholder for a number the business owner must provide.
- **Multiple comparisons.** One outcome, so no correction is needed for the primary test. For the exploratory split by day of most ad exposure (7 tests) plus the overall test, Holm adjustment is applied to the family of 8.
- **Peeking.** Not possible here. The data is one snapshot with no recorded stopping rule or interim looks.

## Results
From the run of `scripts/run_analysis.R` (see `results/summary.csv`):

| | Control (PSA) | Treatment (ad) |
|---|---|---|
| Users | 23,524 | 564,577 |
| Converted | 420 | 14,423 |
| Conversion rate | 1.79% | 2.55% |

- Difference: **+0.77 pp**, relative lift 43.1%.
- 95% CI: **+0.60 pp to +0.94 pp** (Wald); +0.60 to +0.93 pp (bootstrap, B = 2,000). p = 1.7e-13.
- SRM against 50/50: chi-square = 497,769, p < 0.001. **The split is 96.0% treatment, not 50%.** This is the main finding. The 96/4 split may have been a planned holdout, but the source does not say so.
- MDE at 80% power: **+0.26 pp** (14.3% relative). The control arm limits power.
- Power at the assumed 0.25 pp threshold: 78%.
- Day-of-week split (exploratory): 7 of 7 days have positive point estimates; 5 of 7 days have a Holm-adjusted p below 0.05 (Tuesday, Monday, Wednesday, Friday, Saturday). Sunday and Thursday do not. The day variable is measured after assignment, so this is description only.

Decision and reasoning: `memo.md`. Figures: `figures/conversion_by_group.png`, `figures/lift_by_day.png`.

## How to run (Windows, clean clone)
Developed with R 4.6.2. If `Rscript` is not on your PATH, set `$Rscript` below to its full path.

```powershell
git clone https://github.com/Brahimi-Hachem/ab-test-analysis-r.git
cd ab-test-analysis-r
$Rscript = "Rscript"   # or the full path to Rscript.exe
& $Rscript -e "renv::restore(prompt = FALSE)"   # project-local library from renv.lock
& $Rscript scripts/download_data.R              # fetches and checksums the CSV into data/raw/
& $Rscript tests/testthat.R                     # tests
& $Rscript scripts/run_analysis.R               # results/ and figures/
& $Rscript scripts/render_memo.R                # memo.md from results/
```

`tasks.ps1` runs the same steps: `powershell -ExecutionPolicy Bypass -File tasks.ps1 all`.

The real-data test in `tests/testthat/test-data-loader.R` is skipped until the data is downloaded.

## Project structure
```
R/                 data loader with schema checks; statistical functions
scripts/           download_data.R, run_analysis.R, render_memo.R
tests/testthat/    testthat suites (loader, SRM, CI, power, Holm); fixtures/mini_ab.csv
results/           summary.csv, by_day.csv (generated)
figures/           two ggplot figures (generated)
memo.md            one-page decision memo (generated from results/)
renv.lock          locked package versions; renv/ holds the activation script
.github/workflows/ CI: renv restore, tests, advisory lint
```

## Tests
16 test blocks, 45 expectations, all passing locally on Windows with R 4.6.2:
- Loader: schema and types on a fixture; group mapping; missing column, duplicate user id and bad group are rejected; real-data size and split (skipped if no download).
- SRM: exact 50/50 gives chi-square 0; 550/450 gives chi-square 10 (hand calculation) and the matching p-value; a planned 90/10 split.
- CI: Wald interval for 50/100 vs 30/100 against a hand calculation; p-value against `prop.test`; bootstrap is reproducible and agrees with Wald within 0.001.
- Power: matches `pwr` directly; h = 0.2 gives about 80% power at n = 392 per group (Cohen 1988); power at the MDE is 0.8; power equals alpha with no effect.
- Holm: matches a hand-calculated adjustment; adjusted values are bounded by 1 and never below the raw p.

## Limits
- One outcome (conversion). No retention metrics, no revenue, no cost per impression.
- The planned allocation is undocumented. If the 96/4 split was not intended, the result is not valid (see memo).
- Control is a PSA, not no ads. The estimate is ad versus PSA.
- The minimum worthwhile lift (0.25 pp) is my assumption.
- `most ads day` and `total ads` are measured after assignment. They are not valid covariates. The arm means of total ads are almost identical (24.8 each), so the column does not show what each arm was exposed to.
- Single snapshot: no time dimension, no peeking analysis.
- Bootstrap uses 2,000 resamples; the percentile CI is close to the Wald CI at this sample size.
- Not tested on a second dataset; the power calculation uses the pwr approximation.

## Next steps
- Get the allocation and assignment logic from the data owner. This is the blocker.
- Set the minimum worthwhile lift in business terms, then re-run the decision.
- Add a retention analysis (retention_1, retention_7) on a dataset with a clear licence.
- If the test is re-run, pre-register the primary metric, the allocation and the stopping rule before data collection.

## Licence
Code: MIT (see `LICENSE`). Data: CC0 as stated on the Kaggle source page; the data is not redistributed in this repo.

Built with AI assistance for scaffolding and review; data choices, analysis and write-up are mine.
