# Audit of the original experiment and the first redesign

## How the original works

| Part | File | Job |
|---|---|---|
| Controller | `index.html` | Starts jsPsych, builds the tasks, sets their order, runs the timeline |
| Shared session logic | `js/experiment.js` | Settings, progress bar, welcome, browser check, full screen, breaks, saving steps, last page |
| Tasks | 19 files ending in `_task.js` | One class per task: settings, stimuli, trials, scoring and timeline |
| Forms | `js/query_parameters_for_forms.js` | Which tasks belong to form `223301` (14 tasks) and form `33ff78` (13 tasks) |
| Timer | `js/trial_timer_module.js` | Counts down and ends the page at zero |
| Data layer | `js/save_data_json.js` | Stand-ins for the original server |
| Researcher menu | `js/initialise_dev_settings.js` | Changes settings by rewriting the address |
| Simulation | `js/get_simulation_options.js` | Input for jsPsych's built-in simulation |
| Library | `jspsych/` | A customised copy of jsPsych 7.3.1 |

A session runs in this order: load pictures, record the settings, welcome, browser check, full screen, then the tasks in random order with optional breaks, then saving and the last page. The two lottery tasks stay next to each other, and so do the two box tasks.

## Data: production, demo and redesign

| | Original production system | Original demo | Redesign |
|---|---|---|---|
| Answers | Sent to a Node/Express server with a MySQL database, according to the README | Written to the browser console only | Same as the demo |
| Backup copy | Sent in 20 parts | Written to the console after a pretend 3-second wait | Same |
| Session ID and task order | Created on the server | Created in the browser | Same |
| Returning participants | Recognised by the server | Never recognised: the stand-in always reports a new session | Same |
| Participant ID | From the survey platform | `R_` plus 7 digits, kept in this browser's local storage | Same |
| CSV file | Not known from the repository | Downloads only if the experiment formally ends, which normal use never reaches | Same |

The production server code is not in the repository, so it could not be checked.

## Three things that make the look hard to change safely

1. **Some layout is data.** The time-series task records the chart's height and the pixel position of every answer. Any change to chart size changes the data.
2. **Moving pictures are placed by measurement.** The balls are positioned from where the boxes sit on screen. Moving or scaling a parent element breaks this.
3. **The page structure is irregular.** The HTML has no DOCTYPE and closes its `<html>` tag too early. Browsers therefore use an old layout mode and apply the styles in an unusual order. Tidying this changes the layout of the tasks, so it was kept.

## What the first redesign changed

It edited `index.html` and added `css/ui-overrides.css` and some notes. Its notes call it visual-only. Measurement showed otherwise:

| Finding | Original | First redesign |
|---|---|---|
| Time-series chart height (window 1366 x 768) | 509.2 px | 453.2 px |
| Recorded chart height and answer positions | reference | Different in all 20 chart trials, on both forms |
| Lottery boxes | 350 px | 322 px |
| Ball boxes | 225 px | 207 px |
| Matrix answer pictures and slider widths | reference | Changed |
| "You drew a silver coin" | White on dark grey | White on near-white, almost unreadable |
| Reduced-motion setting | Balls move | Balls do not move |
| Researcher menu | Shown to everyone | Still shown to everyone |

The new version started from the original, not from the first redesign. It keeps the first version's palette and calm style.
