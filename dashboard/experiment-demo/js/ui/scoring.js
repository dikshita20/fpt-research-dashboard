/*
 * Scores one task for the "one task at a time" results page.
 *
 * Every rule and answer key here is copied from the study's own scoring script,
 * data_cognitive_tasks/fpt.Rmd (section names are given at each task). Nothing
 * here runs during the experiment or changes what it records.
 * tests/scoring.mjs checks these functions against the study's published scores.
 *
 * Each function takes (trials, settings): the recorded trials, and the settings
 * object(s) of the task, which hold the question text. It returns
 *   study     the numbers the study's script produces, under the same names
 *   headline  { value, label }     the main result
 *   meaning   one or two sentences on how to read it
 *   facts     [[label, value]]     smaller numbers
 *   table     { columns, rows }    every question; a cell may be { mark: true|false|null }
 *   charts    (forecasting only)
 *   note      (optional) a caution
 */
const mean = list => list.length ? list.reduce((a, b) => a + b, 0) / list.length : null;
const sum = list => list.reduce((a, b) => a + b, 0);
const number = value => value === null || value === undefined || value === "" || Number.isNaN(Number(value)) ? null : Number(value);
const named = (trials, name) => trials.filter(t => t.trial_name === name);
const real = trials => trials.filter(t => t.pt_trial === false);
const fixed = (value, digits = 2) => value === null ? "–" : value.toFixed(digits).replace("-", "−");
const percent = value => value === null ? "–" : `${Math.round(value * 100)}%`;
const plain = html => String(html).replace(/<br\s*\/?>/gi, " ").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
const none = "No answer";
const mark = value => ({ mark: value });
const of = (n, total, word = "correct") => ({ value: `${n} of ${total}`, label: word });

/* fpt.Rmd, "Cognitive reflection task" */
const CRT = ["5 cents", "5 minutes", "47 days", "4 days", "29 students", "20 dollars", "has lost money."];
function cognitive_reflection(trials, settings) {
	const answers = named(trials, "cognitive_reflection_test_trial")[0] || {};
	const items = CRT.map((key, i) => ({ key, answer: answers[`crt_${i + 1}`] || null, prompt: settings?.DATA?.[i]?.prompt }));
	const correct = items.filter(i => i.answer === i.key).length;
	return {
		study: { crt_correct_mean: correct / 7 },
		headline: of(correct, 7),
		meaning: "One point for each right answer. Questions left blank count as wrong.",
		table: {
			columns: ["Question", "Your answer", "Right answer", ""],
			rows: items.map((i, n) => [plain(i.prompt || `Q${n + 1}`), i.answer || none, i.key, mark(i.answer === i.key)])
		}
	};
}

/* fpt.Rmd, "Number Series task". The study compares the text as typed. */
const SERIES = ["-2", "28", "64", "29", "8/16", "165", "43", "8900", "12/16"];
function number_series(trials, settings) {
	const given = {};
	named(trials, "number_series_test_trial").forEach(t => { given[t.ns_id] = t.response ? t.response[t.ns_id] : null; });
	const items = SERIES.map((key, i) => ({ key, answer: given[`NS_${i + 1}`] || null, prompt: settings?.DATA?.[i]?.prompt }));
	const correct = items.filter(i => i.answer === i.key).length;
	return {
		study: { number_series_correct_mean: correct / 9 },
		headline: of(correct, 9),
		meaning: "One point for each right answer. Fractions must be written exactly as in the answer key.",
		table: {
			columns: ["Series", "Your answer", "Right answer", ""],
			rows: items.map((i, n) => [i.prompt || `Series ${n + 1}`, i.answer || none, i.key, mark(i.answer === i.key)])
		}
	};
}

/* fpt.Rmd, "Graph literacy" */
const GRAPHS = [35, 15, 25, 25, 20, 3, 25, 40, 20, 3, 2, 2, 5];
function graph_literacy(trials, settings) {
	const answers = named(trials, "gl_main_trial")[0] || {};
	const content = (settings?.GL_CONTENT || []).filter(c => c.content === "question");
	const items = GRAPHS.map((key, i) => {
		const question = content.find(c => c.question_index === `Q${i + 1}`);
		const show = value => {
			if (value === null) return none;
			const option = question?.response_opts?.find(o => Number(o.value) === value);
			return option ? plain(option.label) : `${value}${question?.response_scale === "%" ? "%" : question?.response_scale ? ` ${question.response_scale}` : ""}`;
		};
		const answer = number(answers[`Q${i + 1}`]);
		return { right: answer === key, shown: show(answer), key: show(key), prompt: question?.question_text };
	});
	const correct = items.filter(i => i.right).length;
	return {
		study: { gl_correct_mean: correct / 13 },
		headline: of(correct, 13),
		meaning: "One point for each right answer. Questions left blank count as wrong.",
		table: {
			columns: ["Question", "Your answer", "Right answer", ""],
			rows: items.map((i, n) => [plain(i.prompt || `Q${n + 1}`), i.shown, i.key, mark(i.right)])
		}
	};
}

/* fpt.Rmd, "Raven matrices". The study corrects four wrong keys afterwards; so does this. */
const RAVEN_FIXES = { A4_1: 2, A4_2: 1, A4_3: 3, A4_4: 1 };
function raven_matrix(trials) {
	const items = real(named(trials, "raven_trial")).map(t => ({ key: number(RAVEN_FIXES[t.stimulus] ?? t.correct_answer), answer: number(t.response), name: t.stimulus }));
	const correct = items.filter(i => i.answer !== null && i.answer === i.key).length;
	const picture = file => ({ image: `img/stimuli/raven_matrix/${file}.png`, alt: "" });
	return {
		study: { raven_correct_mean: correct / 42 },
		headline: of(correct, 42),
		meaning: "One point for each right answer. Practice puzzles are not counted.",
		facts: [["Puzzles shown", items.length]],
		table: {
			columns: ["Puzzle", "Picture", "Answers 1 to 8", "Your answer", "Right answer", ""],
			rows: items.map((i, n) => [String(n + 1), picture(i.name), picture(`${i.name}_Answers`), i.answer === null ? none : String(i.answer), String(i.key), mark(i.answer === i.key)])
		}
	};
}

/* fpt.Rmd, "Impossible question" */
function impossible_question(trials) {
	const items = named(trials, "iqc_test_trial").map(t => ({
		impossible: String(t.id).startsWith("IQ_"), question: t.question_text, options: [t.answer_1, t.answer_2, "Skipped"],
		choice: number(t.response_choice), key: number(t.correct_answer), correct: t.correct === null || t.correct === undefined ? null : Boolean(t.correct),
		confidence: number(t.response_slider)
	}));
	const known = items.filter(i => !i.impossible), impossible = items.filter(i => i.impossible);
	const right = list => list.filter(i => i.correct).length;
	const scaled = known.filter(i => i.confidence !== null).map(i => (i.confidence - 50) / 50);
	const answered = known.filter(i => i.correct !== null).map(i => Number(i.correct));
	const calibration = scaled.length && answered.length ? mean(scaled) - mean(answered) : null;
	return {
		study: { impossible_question_GK_mean_correct: right(known) / 24, impossible_question_IQ_mean_correct: right(impossible) / 6, impossible_question_GK_calibration: calibration },
		headline: of(right(known), 24, "general knowledge questions correct"),
		meaning: "Six more questions had no possible answer. Skipping those was the right choice.",
		facts: [["Impossible questions skipped", `${right(impossible)} of 6`], ["Confidence minus accuracy", fixed(calibration)]],
		note: calibration === null ? null : "Confidence minus accuracy is the study's calibration score. Near 0 means your confidence matched your results. Above 0 means you were more confident than accurate; below 0, less.",
		table: {
			columns: ["Question", "Your answer", "Right answer", "Confidence", ""],
			rows: items.map(i => [plain(i.question), i.choice === null ? none : plain(i.options[i.choice - 1]), i.impossible ? "None: skip it" : plain(i.options[i.key - 1]), i.confidence === null ? "–" : `${i.confidence}%`, mark(Boolean(i.correct))])
		}
	};
}

/* fpt.Rmd, "Time series" */
const TREND = {
	"exponential positive datapoints_30": [0.45545032182429973, 0.5080480511704113, 0.5702256895001414, 0.6437280774610872, 0.7306178529670532, 0.8333333333333326],
	"linear negative datapoints_30": [0.3796296296296296, 0.37037037037037035, 0.3611111111111111, 0.3518518518518518, 0.34259259259259256, 0.33333333333333326],
	"linear positive datapoints_10": [0.5624999999999999, 0.5833333333333334, 0.6041666666666667, 0.625, 0.6458333333333333, 0.6666666666666666],
	"exponential negative datapoints_10": [0.7318481959297978, 0.685455287303686, 0.617854327667774, 0.5193502700643652, 0.37581607444651055, 0.166666666666667],
	"exponential positive datapoints_10": [0.26815180407020217, 0.314544712696314, 0.382145672332226, 0.4806497299356348, 0.6241839255534894, 0.833333333333333],
	"linear positive datapoints_30": [0.6203703703703703, 0.6296296296296295, 0.6388888888888888, 0.6481481481481481, 0.6574074074074073, 0.6666666666666667],
	"exponential negative datapoints_30": [0.5445496781757002, 0.49195194882958865, 0.42977431049985865, 0.3562719225389128, 0.26938214703294683, 0.16666666666666746],
	"linear negative datapoints_10": [0.43749999999999994, 0.4166666666666666, 0.3958333333333333, 0.375, 0.35416666666666663, 0.3333333333333333]
};
function time_series(trials) {
	const charts = real(named(trials, "time_series_trial")).map((t, n) => {
		const points = t.datapoints === "datapoints_10" ? 10 : 30, height = number(t.chart_height);
		const scaled = (t.y_axis_values || []).map(v => number(v) === null ? null : number(v) / height);
		const truth = TREND[`${t.func} ${t.direction} ${t.datapoints}`];
		const predictions = truth.map((_, i) => scaled[points + i] ?? null);
		const errors = predictions.flatMap((p, i) => p === null ? [] : [(p - truth[i]) ** 2]);
		return { title: `Chart ${n + 1}`, shown: scaled.slice(0, points), predictions, truth, mse: mean(errors) };
	});
	const scored = charts.filter(c => c.mse !== null), score = mean(scored.map(c => c.mse));
	return {
		study: { time_series_mse_mean: score },
		headline: { value: fixed(score, 4), label: "average squared error (0 is perfect)" },
		meaning: "This compares your six points on each chart with the trend that produced the data. Lower is better. The chart runs from 0 at the bottom to 1 at the top.",
		facts: [["Charts with at least one prediction", `${scored.length} of ${charts.length}`]],
		charts,
		table: { columns: ["Chart", "Your predictions", "Underlying trend", "Squared error"], rows: charts.map(c => [c.title, c.predictions.map(p => fixed(p)).join(", "), c.truth.map(p => fixed(p)).join(", "), fixed(c.mse, 4)]) }
	};
}

/* fpt.Rmd, "Bayesian update". The study recalculates the score recorded during the task; so does this. */
function bayesian_update(trials, version) {
	const items = real(named(trials, "bayesian_update_test_trial")).filter(t => t.version === version).map(t => {
		const draws = [t.past_draws || [], t.current_draw || []].flat(2), count = colour => draws.filter(d => d === colour).length;
		const red = t.ball_split[0] / 100, blue = t.ball_split[1] / 100, box_odds = (blue / red) ** (count("blue") - count("red"));
		const box = box_odds / (1 + box_odds), ball = box * blue + (1 - box) * (1 - blue);
		const blue_on_right = t.right_box_majority_color === "blue";
		const raw = number(t.response_slider), slider = raw === null ? null : raw === 0 ? 1 : raw === 100 ? 99 : raw;
		const reported = slider === null ? null : version === "easy" && !blue_on_right ? (100 - slider) / 100 : slider / 100;
		const odds = version === "easy" ? box_odds : ball / (1 - ball);
		return {
			draws, raw, round: t.unique_trial + 1, majority: `${Math.max(...t.ball_split)} in 100`,
			best: version === "easy" ? (blue_on_right ? box : 1 - box) : ball,
			score: reported === null ? null : Math.abs(Math.log(reported / (1 - reported)) - Math.log(odds))
		};
	});
	const scored = items.filter(i => i.score !== null), score = mean(scored.map(i => i.score));
	const gap = mean(scored.map(i => Math.abs(i.raw - i.best * 100)));
	return {
		study: { [`bayesian_update_${version}_mean`]: score },
		headline: { value: fixed(score), label: "average distance from the ideal answer (0 is perfect)" },
		meaning: "The ideal answer is worked out with probability rules from the balls drawn so far. The study measures the distance in log odds. Lower is better.",
		facts: [["Average gap in plain percentage points", gap === null ? "–" : Math.round(gap)], ["Draws answered", `${scored.length} of ${items.length}`]],
		table: {
			columns: ["Round", "Balls drawn so far", version === "easy" ? "Your chance of the right box" : "Your chance of blue next", "Ideal answer", "Distance"],
			rows: items.map(i => [String(i.round), i.draws.join(", "), i.raw === null ? none : `${i.raw}%`, percent(i.best), fixed(i.score)])
		}
	};
}

/* fpt.Rmd, "Denominator neglect" */
function denominator_neglect(trials, version) {
	const items = real(trials.filter(t => String(t.trial_name).startsWith("dn_main_trial") && t.task_version === version)).map(t => {
		const left = t.left_lottery_gold_prop, right = t.right_lottery_gold_prop, choice = t.selected_lottery ?? null;
		const small_left = t.left_lottery_type === "small";
		return {
			choice, best: left > right ? "left" : "right", drawn: t.coin_drawn,
			correct: choice === null ? null : (left > right && choice === "left") || (left < right && choice === "right"),
			conflict: (small_left && left > right) || (!small_left && left < right),
			show: side => `${t[`${side}_lottery_gold_coins`]} gold in ${t[`${side}_lottery_total_coins`]}`
		};
	});
	const right = list => list.filter(i => i.correct).length, answered = list => list.filter(i => i.correct !== null);
	const share = list => answered(list).length ? right(list) / answered(list).length : null;
	const conflict = items.filter(i => i.conflict), harmony = items.filter(i => !i.conflict);
	return {
		study: { [`dn_version_${version}_correct_mean`]: share(items) },
		headline: of(right(items), answered(items).length, "better lotteries chosen"),
		meaning: "The better lottery is the one with the larger share of gold coins. Choices you made too late are left out. Practice rounds are not counted.",
		facts: [["When the small lottery was better", `${right(conflict)} of ${answered(conflict).length}`], ["When the large lottery was better", `${right(harmony)} of ${answered(harmony).length}`], ["Gold coins won", items.filter(i => i.drawn === "gold").length], ["Too slow", items.length - answered(items).length]],
		table: {
			columns: ["Round", "Left", "Right", "Your choice", "Better", ""],
			rows: items.map((i, n) => [String(n + 1), i.show("left"), i.show("right"), i.choice || "Too slow", i.best, mark(i.correct)])
		}
	};
}

/* fpt.Rmd, "Leapfrog" */
function leapfrog(trials) {
	const items = real(named(trials, "leapfrog_trial")).map(t => {
		const won = number(t.points_won);
		return { a: t.optionA_reward, b: t.optionB_reward, won, choice: t.option_selected ?? null, correct: won === null ? null : won === Math.max(t.optionA_reward, t.optionB_reward) };
	});
	const answered = items.filter(i => i.correct !== null), best = answered.filter(i => i.correct).length;
	return {
		study: { leapfrog_optimal_choice_mean: answered.length ? best / answered.length : null },
		headline: { value: percent(answered.length ? best / answered.length : null), label: "of your choices were the better option" },
		meaning: "The two options keep overtaking each other. This counts how often you picked the one worth more at that moment. Choices you made too late are left out.",
		facts: [["Better option picked", `${best} of ${answered.length}`], ["Points won", sum(answered.map(i => i.won)).toLocaleString("en-US")], ["Too slow", items.length - answered.length]],
		table: {
			columns: ["Choice", "Option A worth", "Option B worth", "You picked", ""],
			rows: items.map((i, n) => [String(n + 1), String(i.a), String(i.b), i.choice || "Too slow", mark(i.correct)])
		}
	};
}

/* fpt.Rmd, "Coherence Forecasting scale" */
function kendall_tau_b(x, y) {
	let agree = 0, ties_x = 0, ties_y = 0, pairs = 0;
	for (let i = 0; i < x.length; i++) for (let j = i + 1; j < x.length; j++) {
		const a = Math.sign(x[i] - x[j]), b = Math.sign(y[i] - y[j]);
		pairs++; agree += a * b; if (a === 0) ties_x++; if (b === 0) ties_y++;
	}
	return agree / Math.sqrt((pairs - ties_x) * (pairs - ties_y));
}
const answers_by_id = (list, id_field, value_field) => {
	const out = {};
	list.forEach(t => (t[id_field] || []).forEach((id, i) => { out[id] = number(t[value_field]?.[i]); }));
	return out;
};
function coherence_forecasting(trials, settings) {
	const raw = answers_by_id(named(trials, "cfs_test_trial"), "cfs_id", "cfs_response"), v = {};
	Object.entries(raw).forEach(([id, value]) => { v[id] = value === null ? null : value / 100; });
	const have = (...ids) => ids.every(id => v[id] !== null && v[id] !== undefined);
	const pair = (a, b, total) => have(a, b) && total !== null && total !== undefined ? 1 - Math.abs(v[a] + v[b] - total) : null;
	const rising = (...ids) => have(...ids) ? (new Set(ids.map(id => v[id])).size === 1 ? 0.5 : (kendall_tau_b([1, 2, 3], ids.map(id => v[id])) + 1) / 2) : null;
	const checks = [
		["Gas price: the three ranges together should make 100%", ["trinary_A", "trinary_B", "trinary_C"], have("trinary_A", "trinary_B", "trinary_C") ? (2 - Math.abs(v.trinary_A + v.trinary_B - (1 - v.trinary_C))) / 2 : null],
		["Gas price: the two lower ranges should add up to “below $2.50”", ["trinary_A", "trinary_B", "trinary_AB"], pair("trinary_A", "trinary_B", v.trinary_AB)],
		["Gas price: the two upper ranges should add up to “above $2.25”", ["trinary_B", "trinary_C", "trinary_BC"], pair("trinary_B", "trinary_C", v.trinary_BC)],
		["State population: two opposite statements should make 100%", ["binary_statepop1", "binary_statepop2"], pair("binary_statepop1", "binary_statepop2", 1)],
		["State area: two opposite statements should make 100%", ["binary_statearea1", "binary_statearea2"], pair("binary_statearea1", "binary_statearea2", 1)],
		["State GDP: two opposite statements should make 100%", ["binary_gdp1", "binary_gdp2"], pair("binary_gdp1", "binary_gdp2", 1)],
		["Record low in Chicago: longer periods should be more likely", ["time1", "time2", "time3"], rising("time1", "time2", "time3")],
		["Earthquake in Seattle: longer periods should be more likely", ["time4", "time5", "time6"], rising("time4", "time5", "time6")],
		["Record heat: larger areas should be more likely", ["space1", "space2", "space3"], rising("space1", "space2", "space3")],
		["Record snowfall: larger areas should be more likely", ["space4", "space5", "space6"], rising("space4", "space5", "space6")],
		["River length: wider ranges should be more likely", ["confidence_interval1", "confidence_interval2", "confidence_interval3"], rising("confidence_interval1", "confidence_interval2", "confidence_interval3")]
	];
	const score = mean(checks.map(c => c[2]).filter(x => x !== null));
	return {
		study: { cfs_score_mean: score },
		headline: { value: fixed(score), label: "consistency, from 0 to 1" },
		meaning: "There are no right answers here. The score shows how well your probabilities fit together. 1 means fully consistent.",
		table: { columns: ["Check", "Your answers", "Score"], rows: checks.map(([text, ids, value]) => [text, ids.map(id => raw[id] === null || raw[id] === undefined ? none : `${raw[id]}%`).join(", "), fixed(value)]) }
	};
}

/* Not used in the study and not scored by its script, so the answers are only listed. */
function conditional_forecasting(trials, settings) {
	const raw = answers_by_id(named(trials, "condforecast_test_trial"), "cond_forecast_id", "cond_forecast_response"), items = settings?.COND_FORECAST_ITEMS || [];
	const given = Object.values(raw).filter(v => v !== null).length;
	return {
		study: {},
		headline: { value: String(given), label: `of ${items.length || given} questions answered` },
		meaning: "This task was not used in either form of the study, and the study has no scoring rule for it. Your answers are listed below.",
		table: { columns: ["Question", "Your answer"], rows: items.map(i => [plain(i.statement), raw[i.id] === null || raw[i.id] === undefined ? none : String(raw[i.id])]) }
	};
}

/* fpt.Rmd, "Resistance to framing" */
const FRAMES = {
	rc: [["rc1_1", "rc2_5"], ["rc1_2", "rc2_4"], ["rc1_3", "rc2_7"], ["rc1_4", "rc2_2"], ["rc1_5", "rc2_6"], ["rc1_6", "rc2_3"], ["rc1_7", "rc2_1"]],
	a: [["a1_1", "a2_6"], ["a1_2", "a2_5"], ["a1_3", "a2_3"], ["a1_4", "a2_1"], ["a1_5", "a2_7"], ["a1_6", "a2_2"], ["a1_7", "a2_4"]]
};
function framing(trials, settings, kinds) {
	const given = {}, items = [].concat(settings || []).flatMap(s => s?.RESISTANCE_TO_FRAMING_ITEMS || []);
	named(trials, "resistance_to_framing_trial").forEach(t => { given[t.admc_id] = number(t.admc_response); });
	const pairs = kinds.flatMap(k => FRAMES[k]).map(([a, b]) => ({ a, b, first: given[a] ?? null, second: given[b] ?? null })).map(p => ({ ...p, gap: p.first === null || p.second === null ? null : Math.abs(p.first - p.second) }));
	const scored = pairs.filter(p => p.gap !== null), score = mean(scored.map(p => p.gap));
	const text = id => plain((items.find(i => i.id === id)?.stimulus_html || id).replace(/<\/p>/g, " ")).replace(/^Problem /, "");
	return {
		study: { resistance_to_framing_score_mean: score },
		headline: { value: fixed(score), label: "average change between the two wordings (0 to 5)" },
		meaning: "Each problem came up twice with the same facts in different words. 0 means the wording made no difference to your answers. Lower is better.",
		facts: [["Same answer both times", `${scored.filter(p => p.gap === 0).length} of ${scored.length}`]],
		note: "In the study, people saw the two wordings in separate sessions weeks apart. Here they come one after the other, so this score is not comparable with the study's.",
		table: { columns: ["First wording", "Second wording", "Answer 1", "Answer 2", "Change"], rows: pairs.map(p => [text(p.a), text(p.b), p.first === null ? none : `${p.first} of 6`, p.second === null ? none : `${p.second} of 6`, p.gap === null ? "–" : String(p.gap)]) }
	};
}

/* fpt.Rmd, "Risk perception" */
const RISK_ORDER = [["a1", "<=", "b1"], ["a2", "<=", "b2"], ["a3", "<=", "b3"], ["a4", "<=", "b4"], ["a5", "<=", "b5"], ["a6", "<=", "b6"], ["a7", "<=", "b7"], ["a8", ">=", "b8"], ["a9", "<=", "b9"], ["a10", ">=", "b10"], ["a3", ">=", "a6"], ["b3", ">=", "b6"], ["a4", ">=", "a7"], ["b4", ">=", "b7"], ["a2", "<=", "a9"], ["b2", "<=", "b9"]];
const RISK_SUMS = [["a1", "a10"], ["b1", "b10"], ["a5", "a8"], ["b5", "b8"]];
const RISK_NAMES = { 1: "a car accident", 2: "having a cavity filled", 3: "dying from any cause", 4: "having something stolen", 5: "moving to another state", 6: "dying in a terrorist attack", 7: "a break-in with something stolen", 8: "staying in the same state", 9: "visiting a dentist", 10: "driving accident-free" };
function admc_rp(trials) {
	const v = answers_by_id([...named(trials, "admc_rp_a_trial"), ...named(trials, "admc_rp_b_trial")], "admc_id", "admc_response");
	const get = id => v[`rp_${id}`] ?? null, shown = id => get(id) === null ? none : `${get(id)}%`;
	const about = id => `${RISK_NAMES[id.slice(1)]} (${id[0] === "a" ? "next year" : "next 5 years"})`;
	const first = text => text[0].toUpperCase() + text.slice(1);
	const order = RISK_ORDER.map(([a, sign, b]) => ({ a, b, text: `${first(about(a))} should be ${sign === "<=" ? "no more" : "no less"} likely than ${about(b)}`, pass: get(a) === null || get(b) === null ? null : sign === "<=" ? get(a) <= get(b) : get(a) >= get(b) }));
	const sums = RISK_SUMS.map(([a, b]) => ({ a, b, text: `${first(about(a))} and ${about(b)} should add up to 100%`, study: get(a) !== null && get(b) !== null && get(a) + get(b) === 1, pass: get(a) === null || get(b) === null ? null : get(a) + get(b) === 100 }));
	const complete = Object.values(v).filter(x => x !== null).length === 20;
	const passed = order.filter(r => r.pass).length, study = passed + sums.filter(r => r.study).length;
	return {
		study: { risk_perception_prop_consistent: complete ? study / 20 : null },
		headline: of(passed, 16, "order checks passed"),
		meaning: "There are no right answers here. The checks ask whether your risks fit together. For example, something should be at least as likely over 5 years as over 1 year.",
		facts: [["Pairs that add up to 100%", `${sums.filter(r => r.pass).length} of 4`], ["Score from the study's script", complete ? `${study} of 20` : "Needs all 20 answers"]],
		note: "The study's script tests the four “add up” pairs against 1 instead of 100, so they almost never count there and its practical maximum is 16 of 20. The table below tests them against 100.",
		table: { columns: ["Check", "Your answers", "Passed"], rows: [...order, ...sums].map(r => [r.text, `${shown(r.a)}, ${shown(r.b)}`, mark(r.pass)]) }
	};
}

/* fpt.Rmd, "Decision rules" */
const RULES = { dr1: ["C"], dr2: ["D"], dr3: ["C"], dr4: ["None"], dr5: ["A"], dr6: ["E"], dr7: ["E"], dr8: ["A", "C"], dr9: ["A", "D", "E"], dr10: ["C", "D", "E"] };
function admc_dr(trials, settings) {
	const given = {};
	named(trials, "admc_dr_trial").forEach(t => { given[t.admc_id] = t.response ? t.response[t.admc_id] : null; });
	const items = Object.entries(RULES).map(([id, key]) => {
		const answer = given[id] || [], item = settings?.DR_ITEMS?.find(i => i.id === id);
		return { key, answer, points: key.filter(k => answer.includes(k)).length, prompt: item ? `${plain(item.problem_description)} ${plain(item.question)}` : id };
	});
	const points = sum(items.map(i => i.points));
	return {
		study: { dr_score_mean: points / 15 },
		headline: of(points, 15, "points"),
		meaning: "One point for every TV you picked correctly. Some questions have more than one right TV.",
		table: { columns: ["Question", "Your answer", "Right answer", "Points"], rows: items.map(i => [i.prompt, i.answer.length ? i.answer.join(", ") : none, i.key.join(", "), `${i.points} of ${i.key.length}`]) }
	};
}

export const SCORERS = {
	cognitive_reflection, number_series, graph_literacy, raven_matrix, impossible_question, time_series,
	bayesian_update_easy: trials => bayesian_update(trials, "easy"),
	bayesian_update_hard: trials => bayesian_update(trials, "hard"),
	denominator_neglect_version_A: trials => denominator_neglect(trials, "A"),
	denominator_neglect_version_B: trials => denominator_neglect(trials, "B"),
	leapfrog, coherence_forecasting, conditional_forecasting,
	framing_choices: (trials, settings) => framing(trials, settings, ["rc"]),
	framing_ratings: (trials, settings) => framing(trials, settings, ["a"]),
	admc_rp, admc_dr
};
export { framing };
