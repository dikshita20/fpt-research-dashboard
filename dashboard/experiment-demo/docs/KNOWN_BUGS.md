# Faults in the original, not repaired

These are in the original code and still in the redesign unless noted. They were left alone because a repair could change the study. Items marked **R** are reproduced by `tests/known_bugs.mjs` or `tests/run_all.mjs`. The rest were found by reading the code or in earlier test runs.

## Could affect data

1. **R: Resizing the window duplicates the lottery coins.** In the lottery task, one resize took the picture from 410 coins to 1,230. Resizing after the trial also causes script errors.
2. **R: Fractions are cut short in number series.** An answer of `3/7` is saved as `3` in `ns_response`. Two of the nine questions have fraction answers. The full text is still in `response`, and the study's own analysis (`data_cognitive_tasks/fpt.Rmd`) reads it from there, so its scores do not depend on the shortened value.
3. **The ball pool is one short.** A "60" box draws from a pool with 59 majority balls out of 100, and a "70" box from 69.
4. **R: Reloading can switch the form.** The participant ID stays the same, but the form is picked again at random.
5. **Sliders count as moved when pressed,** even if the value does not change.
6. **A click anywhere in a chart column is accepted,** including outside the axis range.

## In the study's analysis, not the experiment

- **R: Four of the 20 risk perception checks can hardly ever pass.** `fpt.Rmd` (section "Risk perception") tests whether pairs of answers add up to 1, but answers are recorded from 0 to 100. Each of the four passes for about 0.1% of people, and the highest published score is 0.80. The other 16 checks are not affected. This touches `risk_perception_prop_consistent` in the published data, so the research team should decide. The practice results page shows the study's score and, separately, the same pairs tested against 100.

## Stops something working

7. **R: Conditional forecasting crashes when switched on.** The researcher menu needs an order number that this task lacks, so the original stops before the first page. The redesign does the same with `?dev=1`, but runs the task without it. Neither form uses this task, and its instructions are unfinished ("you will be asked to ...").
8. **R: "Exit experiment" does nothing.** The button has no target, so the experiment never formally ends and the CSV never downloads in normal use.
9. **Refused devices download a CSV.** When the browser check rejects someone, the experiment does end, and a data file lands on their device.
10. **Returning participants are never recognised in the demo.** The stand-in server always reports a new session. Resuming works when it reports saved progress.
11. **Finished tasks still load their pictures after a resume,** because the filter looks them up the wrong way.
12. **R: Built-in simulation waits on some instruction pages** until the timer ends them.
13. **If pictures fail to load twice,** the loading page stays forever.

## Smaller

14. The order setting for one task (`toi`) is ignored in most addresses.
15. The "all tasks" form cannot be selected.
16. The researcher menu lists only tasks that are switched on, so hidden ones can reappear after "Set options".
17. The timer's whole-number check is always true.
18. Two animations of 47 MB and 39 MB load before the box tasks, which is slow on weak connections.
19. The page has no DOCTYPE and its `<html>` tag closes too early. See the [audit](AUDIT.md).
20. Spelling mistakes in participant text are kept word for word: "new tasks starts", "Remeber", "will will".

## Missing by design

- The Shipley tasks have no items, for copyright reasons. Only their instruction pages run.
- There is no consent page. A setting mentions consent, but the code contains none.
