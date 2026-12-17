# Architecture

## Layers

| Layer | Files | Job |
|---|---|---|
| Original research | Everything outside `dashboard/` | Data, scoring pipelines and experiment. Never changed |
| Configuration | `R/00_config.R`, `config/*.csv` | Colours, score definitions, measure directions, short question labels |
| Data access | `R/10_data_access.R` | The only file that reads research data. It has no write functions |
| Summaries | `R/20_summaries.R` | Medians, percentiles and counts of saved scores |
| Presentation | `R/30_charts.R`, `R/40_components.R`, `R/50_*` to `R/56_*`, `www/` | Charts, tables and pages |
| Participant preview | `R/55_participant.R`, `www/preview.js` | Runs in the browser only, with no link to the server |
| Start-up | `Start-FPT-Dashboard.bat`, `run.R`, `app.R` | Finds R, checks packages, serves on 127.0.0.1 |

Each file is read once per start, then kept in memory. Restart the dashboard after re-running a pipeline.

## Adding live data later

This is **not built**. These are the places where it would connect:

1. **Reading.** Pages call functions such as `load_scores()` and `load_sessions()`. A version that reads from a database can replace them, as long as it returns the same columns.
2. **Collecting.** Build this as a separate service with its own storage. It should not write into this repository's data folders.
3. **Participant interface.** `www/preview.js` can guide the design, but a real survey needs approved consent text, secure submission and accessibility review.
4. **Scoring.** New responses should go through the original scoring functions, so that old and new scores stay comparable.

Needed before any live use: ethics approval, real sign-in and access control, a privacy and retention plan, encrypted hosting, backups, and a clear separation of test and real responses.
