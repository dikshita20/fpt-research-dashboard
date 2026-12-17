# Changelog

## Phase 1, 16 December 2026

### Added

Everything new is inside `dashboard/`.

- **Home page** with starting points for researchers, research assistants and participants. These are not logins.
- **Researcher workspace:** overview, performance by question, one page for each of the four forecast formats, group and wave comparisons, cognitive tasks, pilot study, data explorer and scoring methods.
- **Assistant workspace:** study structure, sessions and records, data quality checks, and every dataset with its field definitions.
- **Participant preview:** welcome, study information, consent placeholder, instructions, three practice questions, review and completion. Clearly labelled, and nothing is saved or sent.
- **Documentation** reader for the original guides and pipeline code.
- Search (Ctrl+K), breadcrumbs, filters, CSV downloads, messages for empty results and errors, and layouts for phone, tablet and desktop.
- Windows launcher, automated tests and these documents.

- A redesigned copy of the full experiment in `experiment-demo/`, linked from the Participant preview page. See its own `README.md` and `docs/`.
- 17 December 2026: pick one task in the redesigned experiment and see results at the end. Chart.js is now kept in the project.

### Preserved

- All 5,050 original files are byte-for-byte unchanged.
- Scores are shown as the original pipelines saved them. Nothing is re-scored, removed or filled in. The four scores are never combined.
- Participant, wave, question and group identifiers are unchanged.
- The original experiment demo opens from the Participant preview page, unchanged.

### Display choices to know about

- **Shared group scale.** The original "standardized to the general public" column is blank for the general public. The dashboard shows their own standardized score there, which is the same by definition.
- **Medians, not averages,** because raw S-scores and conditional errors contain extreme values.
- **Chart edges.** When a few extreme answers would squash a chart, its axis stops early and says so. Tables and downloads keep every value.
- **Rounding** is on screen only. Downloads are not rounded.
- **Short question labels,** such as "US firearm background checks", were written for this dashboard. The original wording appears beside them. They are in `config/` and can be edited.

### Not included

- Live data collection, accounts, access control and public hosting.
- Significance tests or new findings.
- Phone support for the experiment. The original asks for a window of at least 840 by 500 pixels and refuses phones.
- Fixes to the four documentation issues in the [baseline audit](BASELINE_AUDIT.md). The research team should decide on those.
- Matching to the three reference images. They were not available, so the colours follow the written brief.
