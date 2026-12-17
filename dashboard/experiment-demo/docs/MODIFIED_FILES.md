# Changed and added files

Compared with `materials/`. Every other file, including all 19 task files, all pictures and jsPsych, is byte-identical.

## Changed

| File | Change |
|---|---|
| `index.html` | Title, description and icon. Zoom allowed. Chart.js loads from the project instead of a public site, at a fixed version. Font Awesome link removed (it drew one icon). Labels for screen readers. New stylesheet and two scripts linked. Researcher menu off unless `?dev=1`. Practice links load only with `?practice=`. Estimated minutes passed to the page. |
| `js/initialise_dev_settings.js` | Three lines, so the menu stays open after "Set options" and "Reset" |
| `README.md` | New guide on top, with the original text kept below |

## Added

| File | Job |
|---|---|
| `css/redesign.css` | The whole design |
| `js/js-external-libs/chart-4.6.3.umd.min.js` | Chart.js 4.6.3 (MIT License), unchanged from `cdn.jsdelivr.net/npm/chart.js@4.6.3/dist/chart.umd.min.js` |
| `js/ui/ui-config.js` | Three display switches |
| `js/ui/presentation.js` | Names the screen type, adds labels and notes |
| `tasks.html`, `results.html`, `css/practice.css` | Pick one task, and see its results |
| `js/ui/task-list.js`, `js/ui/practice.js`, `js/ui/results.js` | The list of tasks, the links shown during a practice task, and the results page |
| `js/ui/scoring.js` | The study's scoring rules, used only by the results page |
| `Start-Experiment.bat`, `serve.py` | Run it on your own computer |
| `docs/` | These reports and screenshots |
| `tests/` | The automated tests |

## Removed

None.
