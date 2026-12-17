# Forecasting Proficiency Test: redesigned experiment

A clearer-looking copy of the original jsPsych 7 experiment in `materials/`. Tasks, wording, answer options, scoring, randomization, timing and recorded data come from the original code: all 19 task files are byte-identical.

**This is a demonstration. It does not store answers anywhere, and it has no consent form.** Read [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) before using it with real participants.

## Start it on your computer

1. Unzip the whole folder.
2. Double-click `Start-Experiment.bat`. Your browser opens a page where you can pick one task, or open the full study.
3. Keep the black window open while you use it. Close it to stop.

You need Windows with Python 3 or Node.js, a current browser and a window of at least 840 x 500 pixels. No internet connection is needed. Opening `index.html` directly does not work, because browsers block this kind of code in plain files.

On a Mac or Linux, run `python3 serve.py` in this folder.

## One task at a time, with results

`tasks.html` lists 17 tasks. Pick one, do it, and see your score and every answer. "Finish now" shows results early. The two Shipley tasks are listed as unavailable, because their questions are not in the project.

- Scores follow the rules in the study's own script, `data_cognitive_tasks/fpt.Rmd`.
- Answers stay in the browser tab and disappear when it closes. Nothing is sent.
- The full study still shows no results. Seeing them could change how people answer.

## Addresses

The launcher prints the address, normally `http://127.0.0.1:3850/`. Only your own computer can open it.

| Add to the address | Effect |
|---|---|
| `tasks.html` | Pick one task and see results |
| nothing | What a participant sees. One of the two forms is picked at random. |
| `?dev=1` | Shows the researcher menu (tasks, order, simulation, skipping the introduction) |
| `?experiment=frm,223301` or `frm,33ff78` | Picks the form |
| `?experiment=sit,true` | Skips the introduction |
| `?experiment=sim,true` | Runs the built-in simulation |
| `&raven_matrix=show,false` | Leaves a task out |

Hiding the menu keeps it out of participants' way. **It is not a security control:** anyone who adds `?dev=1` sees it.

## Switches

`js/ui/ui-config.js` has three: the demonstration notes, the estimated time, and whether the chart, box, lottery and matrix tasks keep the original dark grey surround.

## Documents

| File | Contents |
|---|---|
| [docs/AUDIT.md](docs/AUDIT.md) | How the original works, and what the first redesign changed |
| [docs/REDESIGN_REPORT.md](docs/REDESIGN_REPORT.md) | What was redesigned, why, and how it compares with the original |
| [docs/RESEARCHER_APPROVAL.md](docs/RESEARCHER_APPROVAL.md) | Changes the research team should approve first |
| [docs/KNOWN_BUGS.md](docs/KNOWN_BUGS.md) | Faults found in the original, left as they are |
| [docs/screenshots](docs/screenshots) | Original and redesign side by side |
| [docs/TEST_REPORT.md](docs/TEST_REPORT.md) | What was tested, the results, and what was not tested |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | What is missing before real participants can use it |
| [docs/MODIFIED_FILES.md](docs/MODIFIED_FILES.md) | Every changed and added file |

## Run the tests

Needs Node.js 22 or later, Chrome or Edge, and the original `materials` folder. A full run takes about 25 minutes.

```
node tests/run_all.mjs <path to the original materials folder>
node tests/known_bugs.mjs <path to the original materials folder>
node tests/practice.mjs
node tests/scoring.mjs <path to the study's data_cognitive_tasks folder>
```

---

# Original README

The text below is the README of the original experiment, unchanged.

Demo [here](https://experiment.quorumapp.com/fpt_demo/).

Experiment is built using [jsPsych v7](). The structure is modular with each file defining an individual task, using a class. Classes are then imported in `index.html`. Each task class defines the task's data, trials and timeline, among other stuff (exclusion criteria, task-specific settings, instructions) and the timelines are added to the master timeline in `index.html`. Additional functionality is also defined in separate files (dev settings - `initialise_dev_settings.js` - and custom trial timer - `trial_timer_module.js`).

Changes are made to `save_data_json.js` as the backend was hosted on an AWS server, running `expressJS` and `mySQL` database. Functionality is copied over here into the `save_data_json.js` file and is maximally preserved, with the difference that instead of making POST requests, here we `console.log()` the data.

Note that due to copyright restrictions imposed by Western Psychological Services, the Shipley tasks cannot be shared at all, not even example items.

# Denominator Neglect

Two errors were identified in the used version for publication (and rectified here):
- `choice_type` was set incorrectly for both anchor forms (fixed during data processing)
- display types were designed to be fixed, but the initial indexing of the anchor forms was incorrectly set up so that did not work (i.e. anchoring for that feature did not work, so the the display types were more closely resembling a random process); this is rectified here and will work as expected