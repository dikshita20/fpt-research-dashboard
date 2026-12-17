# Redesign report

## Approach

The original code runs the experiment. The redesign adds one stylesheet and one small script on top, and edits two existing files lightly. jsPsych and every task file stay as they were. Each design choice was measured against the original. Any choice that changed a stimulus or a recorded value was dropped.

## Design

- **Colours:** off-white `#EFF4EF` page, white cards, pale sage `#DCE9E0`, muted teal `#BFD5CE`, powder blue `#C7D9E4` for notes, charcoal `#29332F` for text and buttons. A darker teal, `#4A766C`, marks focus and progress because the palette's teal is too pale to see against white.
- **Type:** serif headings and Open Sans text. Both come from the computer or the project, not from a font site.
- **Panels without size:** white areas behind charts and pictures are drawn as shadows, which take up no room, so nothing inside them moves or shrinks.
- **Motion:** almost none. The reduced-motion setting affects the interface only, never a stimulus.

## Screen by screen

Side-by-side pictures are in [screenshots](screenshots). Point totals differ between the two sides because each picture comes from a separate random session.

| Screen | Original | Redesign |
|---|---|---|
| Welcome | Plain text, "Next" button | Card with heading, estimated time, "Start" button and a demonstration note. Same study text. |
| Browser check | Plain text | Card with the same 840 x 500 pixel rule |
| Instructions | Long lines on grey | Card, shorter lines, more space. Same words and pictures. |
| Time-series forecasting | Chart on grey | White panel. Same chart, axes, values and size. |
| Lotteries, boxes and balls | Dark grey surround | Light surround, with a switch back. Same pictures and sizes. |
| Sliders | Browser default | New colours, same length and same values |
| Question pages | Small round buttons | Larger buttons and text boxes, clear focus ring |
| Matrix puzzles | Dark grey page | Pale sage around the same pictures |
| Coin result | White or gold text on grey | Same text on a dark plate, so both stay readable |
| Progress | Thin bar on the left | Clearer bar with a percentage, still on the left as the instructions say |
| Timer | Hourglass symbol | Clock in a pill, still at the upper right as the instructions say |
| Last page | Plain text, "Exit" does nothing | Card. After "Exit", a line says the window can be closed. No scores or answers shown. |
| Researcher menu | Shown to everyone | Shown only with `?dev=1` |

**Estimated time** is not invented. It adds up the minutes the original sets for each task, plus its two introduction steps: about 85 minutes for form `223301` and 72 for `33ff78`.

## Compared with the original

| | Same as the original? |
|---|---|
| Tasks, wording, answer options, scoring | Yes. All 19 task files are byte-identical. |
| Task order, conditions and random draws | Yes, with the same starting seed |
| Time limits and their effect | Yes |
| Recorded fields and values | Yes, in every comparison made. See the [test report](TEST_REPORT.md). |
| Size of charts, pictures and answer scales in the tasks | Yes |
| Checkpoints, IDs, simulation, address settings | Yes |
| Colours, spacing, text width, control size | No, on purpose. See [changes to approve](RESEARCHER_APPROVAL.md). |
| Conditional forecasting (in neither form) | The original crashes on it because its menu is always on. The redesign runs it while the menu is off. See [known bugs](KNOWN_BUGS.md). |

## Accessibility

- Every control and picture has a name that screen readers can announce.
- Visible focus ring. The introduction and the researcher menu work from the keyboard.
- Zoom is no longer blocked.
- Text contrast is at least 4.5 to 1.

**Limits that remain:**

- The time-series task needs a mouse or other pointer, because answers are given by clicking the chart.
- Stimulus pictures have general descriptions only. A detailed description could give away an answer.
- Phones are refused, as in the original.
- Instruction pictures and animations still show the old grey design. Replacing them would change the instructions.
