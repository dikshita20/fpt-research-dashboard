# FPT Research dashboard

A local app for exploring the Forecasting Proficiency Test repository. It reads the original files and never changes them.

## Start it

1. Double-click **`Start-FPT-Dashboard.bat`** in this folder.
2. Your browser opens <http://127.0.0.1:3838>. The first start can take longer if R packages need installing.
3. Keep the black window open while you work. Close it to stop.

You need R 4.6 for Windows. Only this computer can reach the dashboard. There is no login, and the workspaces are not access-controlled.

| If you see | Do this |
|---|---|
| "R was not found" | Install R from <https://cran.r-project.org/bin/windows/base/>, then try again |
| "already running" | Nothing. The running dashboard opens in your browser |
| "Port 3838 is used by another program" | Use the address shown in the window, usually port 3839 |
| "The dashboard has stopped" in the browser | Start it again, then select **Reload** |

## Show it to someone (about 8 minutes)

1. **Home.** Point out the three starting points and the approval rating chart. The dashed line is what really happened.
2. **Researcher workspace, Research overview.** Four ways of asking, each with its own score.
3. **Forecasting performance.** Select any row. That question opens with its full wording, answers and scores.
4. **Quantile forecasts.** Change the wave and the group, then select **Download CSV**.
5. **Compare groups.** Both groups on the scale the original pipeline provides for this.
6. **Scoring methods.** Open "Show the original code". It is read live from the original file.
7. **Assistant workspace, Data quality.** Then open **Sessions and records** and select a session.
8. **Participant preview.** Walk through it. Nothing is saved or sent. Try the phone size.
9. Press **Ctrl+K** anywhere and type `inflation`.

## Run the tests

From this folder:

```powershell
& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" tests/run_tests.R
```

With the dashboard running, and Chrome or Edge installed:

```powershell
& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" tests/browser_tests.R
```

The tests also need the `testthat` and `chromote` packages.

## More

- [What changed](docs/CHANGELOG.md)
- [Test report](docs/TEST_REPORT.md)
- [Architecture, and how live data could be added later](docs/ARCHITECTURE.md)
- [Audit of the original repository](docs/BASELINE_AUDIT.md)
