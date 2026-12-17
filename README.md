# FPT Research dashboard

A local dashboard for the Forecasting Proficiency Test (FPT), Study 2, and a redesigned copy of its jsPsych experiment.

**This is a demonstration.** It collects no data, has no login, and is not ready for real participants.

| Folder | What it is |
|---|---|
| [`dashboard/`](dashboard/README.md) | The dashboard (R Shiny). Runs on your own computer. |
| [`dashboard/experiment-demo/`](dashboard/experiment-demo/README.md) | The redesigned experiment. Pick one task and see your results, or open the full study. |

## Try the experiment

Download this repository, open `dashboard/experiment-demo` and double-click `Start-Experiment.bat`. You need Windows with Python 3 or Node.js. On a Mac or Linux, run `python3 serve.py` in that folder.

## Put the experiment online

`vercel.json` tells Vercel to publish `dashboard/experiment-demo` and open the task list first. Import this repository in Vercel and keep the default settings. Online, it is still a demonstration and saves no answers.

The dashboard cannot run on Vercel, because it needs R and the study's data files.

## Run the dashboard

The study's data files are **not** included here. The dashboard reads them from the folder above `dashboard/`, so put these folders from the original study repository next to it:

`data_forecasting`, `data_cognitive_tasks`, `data_pilot_forecasting`, `data_pilot_cognitive_tasks`, `materials`, and the original `README.md`

Then double-click `dashboard/Start-FPT-Dashboard.bat`. You need R 4.6 for Windows.

## Credit and reuse

The study, its tasks, questions and pictures belong to their authors. The original experiment code comes from the FPT research team. Their papers:

- [The Forecasting Proficiency Test: A General Use Assessment of Forecasting Ability](https://osf.io/preprints/psyarxiv/a7kdx)
- [The Psychometric Properties of Probability and Quantile Forecasts](https://osf.io/preprints/psyarxiv/2m4ya)
- [Identifying good forecasters via adaptive cognitive tests](https://arxiv.org/abs/2411.11126)

The original files came without a license, so this repository does not grant one. Ask the authors before reusing their material. Included libraries, such as jsPsych and Chart.js, keep their own licenses.
