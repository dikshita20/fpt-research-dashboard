# Changes the research team should approve

Recorded data matched the original in automated runs. That shows the software behaves the same. It **cannot** show that people will answer the same. Each item below changes what participants see and could affect answers, so it needs a decision before real data collection, above all if results will be compared with Study 2.

| Change | Why it could matter | How to undo it |
|---|---|---|
| Light surround behind the charts, boxes, lotteries and matrices | Changes contrast and how colours look | `STIMULUS_SURROUND: "original"` in `js/ui/ui-config.js` |
| Light page behind the Leapfrog task | Same reason. The switch above does not cover this task. | `css/redesign.css` |
| Row and heading shading in the TV-choice tables | May guide the eye along rows | `css/redesign.css` |
| Lottery label is powder blue, not plum | Colour may draw attention | `css/redesign.css` |
| Slider colours and handle | May change how people use the scale. Length and values are unchanged. | `css/redesign.css` |
| Larger round buttons and text boxes | Easier to hit, so answers may be faster | `css/redesign.css` |
| Coin result on a dark plate | Easier to read | `css/redesign.css` |
| Shorter text lines | May change reading speed | `css/redesign.css` |
| Estimated time on the welcome page | May change who continues | `SHOW_DURATION: false` |
| Demonstration notes | Must go before real use | `DEMO: false` |
| "Start" instead of "Next" on the welcome page | Wording of one button | `js/ui/presentation.js` |
| "You can now close this window." after "Exit" | New sentence | `js/ui/presentation.js` |
| Researcher menu hidden | Participants can no longer change settings by accident | `SHOW_DEV_OPTIONS` in `index.html` |
| Zoom allowed | Zooming changes the window size in pixels, and with it the recorded chart height. The original blocked zoom on touch devices only. | `viewport` line in `index.html` |
| Chart.js fixed at version 4.6.3 and kept in the project | The original loads whichever version is newest from a public site, so its charts could change without notice. The copy is identical to the one that site served on 16 December 2026. | `index.html` |

To go back completely, use the untouched original in `materials/`.
