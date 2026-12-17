/* Draws results.html from the answers that js/ui/practice.js left in this tab. */
import { SCORERS } from "./scoring.js";
import { find_task, task_url } from "./task-list.js";

const root = document.querySelector("#results");
const el = (tag, props = {}, ...children) => { const e = Object.assign(document.createElement(tag), props); e.append(...children.filter(c => c !== null && c !== undefined)); return e; };
const svg = (tag, attributes, ...children) => { const e = document.createElementNS("http://www.w3.org/2000/svg", tag); Object.entries(attributes).forEach(([k, v]) => e.setAttribute(k, v)); e.append(...children); return e; };

function cell(value) {
	if (value && typeof value === "object" && "mark" in value) {
		const [text, kind] = value.mark === true ? ["✓ Yes", "yes"] : value.mark === false ? ["✗ No", "no"] : ["–", "blank"];
		return el("td", { className: `mark ${kind}` }, text);
	}
	if (value && typeof value === "object" && value.image) return el("td", {}, el("img", { src: value.image, alt: value.alt, loading: "lazy" }));
	return el("td", {}, String(value));
}

function table(data) {
	const head = el("tr", {}, ...data.columns.map(c => el("th", { scope: "col" }, c || "Correct")));
	const body = el("tbody", {}, ...data.rows.map(row => el("tr", {}, ...row.map(cell))));
	return el("div", { className: "scroll", tabIndex: 0, role: "region", ariaLabel: "Every answer" }, el("table", {}, el("thead", {}, head), body));
}

function chart(c) {
	const W = 300, H = 170, pad = 8, n = c.shown.length + 6;
	const x = i => pad + i * (W - 2 * pad) / (n - 1), y = v => H - pad - Math.min(1, Math.max(0, v)) * (H - 2 * pad);
	const line = points => points.map(([i, v], k) => `${k ? "L" : "M"}${x(i).toFixed(1)} ${y(v).toFixed(1)}`).join("");
	const start = c.shown.length, title = text => { const t = svg("title", {}); t.textContent = text; return t; };
	const picture = svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": `${c.title}: your predictions and the underlying trend. Values are in the table below.` },
		svg("rect", { x: x(start - 0.5), y: 0, width: W - x(start - 0.5), height: H, class: "ahead" }),
		svg("path", { d: line(c.shown.map((v, i) => [i, v])), class: "past" }),
		svg("path", { d: line(c.truth.map((v, i) => [start + i, v])), class: "truth" }),
		...c.predictions.flatMap((v, i) => v === null ? [] : [svg("circle", { cx: x(start + i), cy: y(v), r: 4.5, class: "guess" }, title(`Point ${i + 1}: you ${v.toFixed(2)}, trend ${c.truth[i].toFixed(2)}`))]));
	return el("figure", {}, picture, el("figcaption", {}, el("strong", {}, c.title), c.mse === null ? " No predictions" : ` Squared error ${c.mse.toFixed(4)}`));
}

function charts(list) {
	const key = (kind, text) => el("span", { className: `key ${kind}` }, text);
	return el("section", {}, el("h2", {}, "Your charts"),
		el("p", { className: "legend" }, key("past", "Past values"), key("guess", "Your predictions"), key("truth", "Underlying trend")),
		el("div", { className: "charts" }, ...list.map(chart)));
}

function download(csv, id) {
	const link = el("a", { href: URL.createObjectURL(new Blob([csv], { type: "text/csv" })), download: `practice_${id}.csv` });
	link.click();
	setTimeout(() => URL.revokeObjectURL(link.href), 1000);
}

function nothing(text) {
	root.append(el("h1", {}, "No results to show"), el("p", { className: "lead" }, text), el("a", { className: "button", href: "tasks.html" }, "Choose a task"));
}

function show(saved, task) {
	const settings = task.run ? saved.settings : saved.settings[0];
	const result = SCORERS[saved.id](saved.trials, settings);
	document.title = `${task.name}: your results`;
	const time = saved.seconds < 90 ? `${saved.seconds} seconds` : `${Math.round(saved.seconds / 60)} minutes`;
	const rows = result.table.rows.length;
	root.append(...[
		el("p", { className: "kicker" }, task.name),
		el("h1", {}, "Your results"),
		saved.completed ? null : el("p", { className: "notice" }, "You stopped before the end, so this covers only part of the task. Questions you did not reach may count as unanswered."),
		el("section", { className: "headline" },
			el("p", { className: "score" }, el("strong", {}, result.headline.value), el("span", {}, result.headline.label)),
			el("p", {}, result.meaning),
			el("dl", {}, ...[...(result.facts || []), ["Time taken", time]].map(([k, v]) => el("div", {}, el("dt", {}, k), el("dd", {}, String(v))))),
			result.note ? el("p", { className: "small" }, result.note) : null),
		el("div", { className: "actions" },
			el("a", { className: "button", href: "tasks.html" }, "Choose another task"),
			el("a", { className: "button quiet", href: task_url(task) }, "Do this task again"),
			saved.csv ? el("button", { className: "button quiet", type: "button", onclick: () => download(saved.csv, saved.id) }, "Download my answers (CSV)") : null),
		result.charts?.length ? charts(result.charts) : null,
		rows ? el("details", { open: rows <= 50 }, el("summary", {}, `Every answer (${rows})`), table(result.table)) : null,
		el("p", { className: "small end" }, "Scored with the rules in the study's own script. These results are for trying the tasks. They are not saved, not part of the research data, and not a test of ability. They disappear when you close this tab.")].filter(Boolean));
}

let saved = null;
try { saved = JSON.parse(sessionStorage.getItem("fpt-practice")); } catch { /* treated as nothing saved */ }
const task = saved && find_task(saved.id);
if (!task) nothing("Results appear here after you finish a task. They are kept only while the tab is open.");
else if (!saved.trials.some(t => t.pt_trial !== true && t.trial_name !== "break_trial" && !/interblock|between/.test(t.trial_name))) nothing(`You left “${task.name}” before answering anything that counts.`);
else show(saved, task);
