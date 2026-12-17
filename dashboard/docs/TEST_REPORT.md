# Test report

Run on 16 December 2026, on Windows 11 with R 4.6.2.

## Result

- **Original files:** all 5,050 match the SHA-256 hashes taken before work began.
- **Data checks:** 12 tests, 776 checks, all passed (`tests/run_tests.R`).
- **Browser checks:** 59 of 59 passed (`tests/browser_tests.R`), three runs in a row, and again with two browsers open at once.

## Before and after

| Point | Before | After |
|---|---|---|
| Original functionality | Four pipelines and the experiment demo ran | Same files, unchanged. The demo also opens from the dashboard |
| Datasets | Hashes recorded | Every hash matches |
| Calculations | Re-run reproduced the saved scores | The original scoring functions, applied again to all 93,117 forecasts, give the saved scores (tolerance 1e-9) |
| Baseline outputs | Row and participant counts recorded | The dashboard shows the same counts |
| Filters | None | Tested on all four formats. Filtered rows match the original file |
| Navigation | None | Sidebar, search, back button, row selection and unknown addresses tested |
| Charts | None | One answer chart built for every question in every format. Medians checked by a separate calculation |
| Tables | CSV files only | Every original column and value matches, read with a different CSV reader |
| Exports | CSV files only | Filtered downloads match row for row. The original file download is byte-identical |
| Empty results | None | Shows a message, not an error |
| Errors | None | Missing file, unknown dataset, lost connection, R not found and port in use all give clear messages |
| Windows | Pipelines ran | Started with `Start-FPT-Dashboard.bat` |
| Launch | No app | <http://127.0.0.1:3838>, this computer only |

Also checked: no sideways scrolling on any page at 1440, 820 and 390 pixels, no browser script errors, and the participant preview sends and stores nothing.

## Problems found and fixed during testing

- Table headings did not line up with their columns.
- The outcome label covered data in some charts.
- Extreme answers squashed some charts flat.
- Large numbers appeared as `1.692e+6`.
- Some browser checks clicked before the page had finished loading and failed now and then. The checks now wait for the server. The app itself was not at fault.

## Not tested

- The step that rebuilds the cognitive-task cache from the raw session files.
- HTML reports from the pipelines, because Pandoc is not installed.
- The original experiment from start to finish. Its built-in simulation stopped partway, at the "Binary choice task" examples. The same happened before any work began.
- Screen readers, real phones, and Firefox or Safari. Phone and tablet sizes were tested in a resized Chromium browser.
- Other computers, including a first start that has to install R packages.
- Many people using it at once. It handles one request at a time.
