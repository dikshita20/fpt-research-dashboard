# Test report

**Full run: 17 December 2026. 109 of 110 checks passed, and recorded data matched in every session.** Full output: [test-output.txt](test-output.txt).

The one failure was the 800 x 600 window check. It passed in all seven quiet reruns. The test waited a fixed 1.5 seconds for a message; it now waits for the message itself. The likely cause is a slow moment on the computer, since the tests do time out when several run at once, but this exact failure was not reproduced.

## How the comparison works

A scripted participant takes the original and the redesign with the same random seed and gives the same answers in both. The test then compares every recorded field. Clocks run 8 to 10 times faster than normal, except where real time is being tested. Windows 11, Google Chrome, no visible window.

Reaction times and other clock readings are left out of the comparison, because they differ between any two runs. So is the measured screen refresh rate.

## Original against redesign

| Session | Trials | Fields compared | Differences |
|---|---|---|---|
| Form `223301`, start to finish | 1,257 | 22,640 | 0 |
| Form `33ff78`, start to finish | 1,309 | 23,726 | 0 |
| Nobody answers, every timer runs out | 85 | 1,116 | 0 |
| Window 840 x 500 | 356 | 6,360 | 0 |
| Window 1024 x 768 | 356 | 6,360 | 0 |
| Window 1440 x 900 | 356 | 6,360 | 0 |
| Window 1920 x 1080 | 356 | 6,360 | 0 |
| Returning participant | 29 | 328 | 0 |
| Conditional forecasting (in neither form) | 22 | 245 | 0 |

CSV columns, number of random draws, interaction events and the size of every stimulus and task answer scale also matched in each.

For conditional forecasting, the original had to run with its own menu switch off, because it crashes otherwise. The test changed that one line in memory, not on disk.

## Your checklist

| Item | Result |
|---|---|
| All task modules load | Pass |
| No missing scripts, pictures or stimuli | Pass |
| No page errors | Pass, except the original's own faults in [known bugs](KNOWN_BUGS.md) |
| Randomization and task order | Pass. Same order as the original for 12 random starts, and paired tasks stay together. |
| Timers | Pass, including one real-time check |
| Progress bar | Pass |
| Checkpoints, restart and resume | Pass, using a stand-in answer that reports saved progress. The demo itself never resumes. |
| CSV export | Pass when the experiment is ended by the test. In normal use neither version reaches it. |
| Developer settings and address settings | Pass |
| Simulation | Pass. Same trials in both versions. |
| Last page | Pass |
| Desktop, laptop, tablet, phone | Pass for layout. Small windows and phones get the original's message. |
| Keyboard, focus, names for screen readers, contrast | Pass. Contrast was calculated from the palette. |

## One task at a time (`tasks.html`)

- **Tasks to results: 90 of 90 checks passed.** A scripted participant did all 17 tasks from the list to the results page. Only the chosen task ran, every answer was listed, and the practice links covered nothing.
- **Scores: 30,675 of 30,678 published scores reproduced.** The results page's scoring was run on the study's raw session files and compared with its published summary. The other three belong to people who repeated or half-finished a task.
- **No outside sites:** the redesign loaded nothing from the internet in any compared session.

## Not tested

- Real people, and whether the new look changes how they answer
- Firefox and Safari
- Real tablets and phones (their sizes were imitated in Chrome)
- A real screen reader (the names it would read were checked, not the experience)
- Complete sessions by keyboard only
- The production server, which is not in the repository
- Slow connections, once the study is on a real website
- Shipley questions, which are not in the repository

## Notes

- An earlier run showed 94 of 98. One failure was the README, not yet written. Three came from the conditional forecasting crash in the original, which the test had not allowed for.
- Question order differs between the two sides of the screenshots. Pausing for pictures changes the random draws. Two runs of the original differ from each other in the same way.
- `tests/known_bugs.mjs` reproduced the faults marked **R** in [known bugs](KNOWN_BUGS.md) on the original.
