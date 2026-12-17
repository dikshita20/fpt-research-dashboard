# Baseline audit

Audited 16 December 2026, before any application code was written. Nothing outside `dashboard/` was changed.

## Summary

- The repository has **no dashboard and no Shiny app**. It holds four R Markdown pipelines, their data, and one browser app: the jsPsych cognitive-task experiment in `materials/`.
- All four pipelines ran on R 4.6.2 and **reproduced the committed results** (value for value, tolerance 1e-9).
- The experiment demo runs at desktop width. Below 840 px it stops at a blank screen.
- The folder is an extracted zip, not a Git repository, so there was no Git status or history to check. SHA-256 hashes of all 5,050 original files were recorded instead.

## Existing functionality

| Part | What it does | Output |
|---|---|---|
| `data_forecasting/FPT Forecasting.Rmd` | Reads the Qualtrics exports, keeps wave 7 completers, scores four forecast formats | `processed_data/*.csv`, `scores_all.RData`, Berlin numeracy data |
| `data_pilot_forecasting/FPT Forecasting Pilot.Rmd` | Scores the pilot's quantile forecasts and quantile/probability consistency | `pilot scores.csv`, `consistency scores.csv` |
| `data_cognitive_tasks/fpt.Rmd` | Processes jsPsych session files and scores every task | 18 task datasets, 2 summary files, codebooks |
| `data_pilot_cognitive_tasks/fpt.Rmd` | The same for the pilot | Same structure |
| `materials/index.html` | The cognitive-task experiment in demo mode | Logs to the browser console, then downloads a CSV in the browser |
| `.github/workflows/*.yml` | Re-runs each pipeline on GitHub (R 4.2.0) | Commits refreshed files |

## Architecture

- **Pipelines:** R, tidyverse, `chemometrics::sd_trim`, `officer` for Word codebooks. Data is loaded by `read_qualtrics_data()` and, for the cognitive tasks, `get_data()`.
- **Scoring functions:** `sscore()`, `ord_bs()`, `winsorize()`. Binary Brier scores and conditional errors are computed inline.
- **Experiment:** jsPsych 7 with one JavaScript class per task. It loads Chart.js and Font Awesome from public CDNs. Its backend calls have been replaced with `console.log()`.

## Existing user journeys

1. **Analyst:** read the READMEs, find the right CSV, load it in R, and look up columns in a Markdown or Word codebook.
2. **Maintainer:** edit an `.Rmd` or raw file; GitHub re-runs the pipeline.
3. **Participant (demo):** welcome, browser check, full screen, then tasks with breaks, then debrief. A gear menu changes task settings.

None of the pipelines draws a chart.

## Baseline outputs

| Dataset | Rows | Participants | Re-run matches |
|---|---:|---:|---|
| `scores_quantile.csv` | 57,306 | 1,194 | Yes |
| `scores_probability with pre-set bins.csv` | 14,322 | 1,194 | Yes |
| `scores_binary probability.csv` | 15,054 | 1,194 | Yes |
| `scores_conditional.csv` | 6,435 | 1,194 | Yes |
| `pilot scores.csv` | 3,908 | 312 | Yes |
| `consistency scores.csv` | 283 | - | Yes |
| Cognitive summaries, by session and by participant | 2,378 and 1,194 | 1,194 | Yes |
| Pilot cognitive summaries | 333 and 181 | 181 | Yes |
| 36 cognitive task datasets | - | - | Yes, all 36 |

The 1,194 scored participants are 1,147 general public and 47 superforecasters.

How the re-run was done:

- In a temporary copy, so the originals were never written to.
- The forecasting pipelines ran from raw data with the cache off. The cognitive pipelines ran from their committed cache; the step that rebuilds it from the raw session files was **not** re-run.
- The code chunks were extracted and run directly. HTML reports were not rendered, because Pandoc is not installed.

## Usability problems

- There is no way to see results without writing R.
- Questions appear only as codes such as `G1948`. The wording exists, but only inside header rows of the raw Qualtrics exports.
- Score direction is easy to miss. Lower is better for all four forecasting scores and some cognitive measures; higher is better for the rest.
- Raw S-scores are in each question's own unit, so averaging them across questions is meaningless. Nothing warns about this.
- Field definitions are split between Markdown and 25 separate Word files.
- The experiment demo uses grey, orange and purple styling, shows its developer menu to everyone, and gives no message on small screens.

![Original experiment, welcome screen](screenshots/baseline/01_welcome.png)

![Original experiment, settings menu](screenshots/baseline/02_dev_settings.png)

## Documentation issues found

These were **not corrected**. The research team should decide on each.

1. **Trimming.** The codebook says S-scores and conditional errors are standardized on the "middle 80%". The code uses `mean(x, trim = 0.2)`, which drops 20% from *each* end and so keeps the middle 60%. `sd_trim(trim = 0.2)` drops the 20% of values furthest from that mean.
2. **Units.** `M5680` is recorded in `MtCO2`, but participants were asked for a percentage change. `G2341` is recorded as `count`, but the question asks for thousands.
3. **Berlin numeracy.** `berlin_numeracy_score_sum` is documented as a sum. The code divides it by 4, so it is a proportion.
4. **Wave 7 binary outcomes.** A code comment says the time horizon changed for four questions. Only two outcomes differ between the two resolution columns (`G1948`, `G2404`).

## Missing from the repository

- A `LICENSE` file.
- Field definitions for the pilot's forecasting conditions (`Format`, `Frame`, `qorder`).
- A codebook for `data_coherence_forecasting_scores` (marked TODO in the code).
- The Shipley task items, which are withheld for copyright reasons.
- Saved scores for the wave 2, 4 and 6 probability forecasts with personalised bins. The pipeline computes them but does not save them.
