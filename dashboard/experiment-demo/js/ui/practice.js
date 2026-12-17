/*
 * One task at a time. index.html loads this only when the address has ?practice=<task>.
 * It adds two links, and when the task ends it passes the answers to results.html
 * through sessionStorage: they stay in this browser tab and vanish when it closes.
 * It does not touch the task, its timers or what is recorded.
 */
const KEEP = ["DATA", "GL_CONTENT", "COND_FORECAST_ITEMS", "RESISTANCE_TO_FRAMING_ITEMS", "DR_ITEMS"];

export function start(jsPsych, tasks, id) {
	let done = false;
	const finish = completed => {
		if (done) return;
		done = true;
		const all = jsPsych.data.get();
		const trials = all.values()
			.filter(t => t.trial_name && !/feedback|instructions|fixation|session_parameters|async_data_save/.test(t.trial_name))
			.map(t => { const copy = { ...t }; if (t.trial_name !== "raven_trial") delete copy.stimulus; return copy; });
		const settings = Object.values(tasks).map(task => Object.fromEntries(KEEP.filter(k => k in task.settings).map(k => [k, task.settings[k]])));
		const result = { id, completed, trials, settings, seconds: Math.round(jsPsych.getTotalTime() / 1000), csv: all.csv() };
		try {
			sessionStorage.setItem("fpt-practice", JSON.stringify(result));
		} catch {
			sessionStorage.setItem("fpt-practice", JSON.stringify({ ...result, csv: null })); // too large for the tab's storage
		}
		location.href = "results.html";
	};

	const bar = document.createElement("nav");
	bar.id = "practice-bar";
	bar.setAttribute("aria-label", "Practice");
	bar.innerHTML = `<a href="tasks.html">All tasks</a><button type="button">Finish now</button>`;
	bar.querySelector("button").addEventListener("click", () => finish(false));
	document.body.append(bar);

	const at_end = () => document.querySelector("#exit_button") && finish(true);
	new MutationObserver(at_end).observe(document.querySelector("#jspsych-target"), { childList: true, subtree: true });
	at_end();
}
