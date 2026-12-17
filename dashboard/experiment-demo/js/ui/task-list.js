/*
 * The tasks offered on tasks.html. Each opens the normal experiment with every
 * other task switched off through the address settings the original already has.
 */
const ALL = ["leapfrog", "admc_rc1", "admc_a1", "admc_rc2", "admc_a2", "admc_dr", "admc_rp", "denominator_neglect_version_A", "denominator_neglect_version_B", "graph_literacy", "impossible_question", "time_series", "bayesian_update_easy", "bayesian_update_hard", "cognitive_reflection", "number_series", "coherence_forecasting", "raven_matrix", "conditional_forecasting", "shipley_vocab", "shipley_abstraction"];
const IN_FORM = {
	"223301": ["time_series", "leapfrog", "impossible_question", "denominator_neglect_version_A", "denominator_neglect_version_B", "bayesian_update_easy", "bayesian_update_hard", "shipley_vocab", "shipley_abstraction", "admc_rc1", "admc_a2", "admc_rp", "coherence_forecasting", "graph_literacy"],
	"33ff78": ["time_series", "leapfrog", "impossible_question", "denominator_neglect_version_A", "denominator_neglect_version_B", "bayesian_update_easy", "bayesian_update_hard", "cognitive_reflection", "number_series", "raven_matrix", "admc_rc2", "admc_a1", "admc_dr"]
};

// minutes: duration_mins in each task file. run: the original tasks it opens.
export const GROUPS = [
	{ title: "Reasoning and numbers", tasks: [
		{ id: "cognitive_reflection", name: "Cognitive reflection", about: "Seven short word problems with four options each.", minutes: 5 },
		{ id: "number_series", name: "Number series", about: "Find the missing number in nine series.", minutes: 4 },
		{ id: "raven_matrix", name: "Matrix reasoning", about: "Choose the figure that completes a pattern. 42 puzzles after 5 for practice.", minutes: 10 },
		{ id: "graph_literacy", name: "Graph literacy", about: "Read eight graphs and answer 13 questions.", minutes: 5 }
	] },
	{ title: "Forecasting and probability", tasks: [
		{ id: "time_series", name: "Time series forecasting", about: "Look at past values on a chart and place the next six points.", minutes: 6 },
		{ id: "bayesian_update_easy", name: "Belief updating: which box?", about: "Watch balls being drawn and judge which box they came from.", minutes: 7 },
		{ id: "bayesian_update_hard", name: "Belief updating: next ball", about: "Watch balls being drawn and judge the chance that the next one is blue.", minutes: 7 },
		{ id: "coherence_forecasting", name: "Coherence forecasting", about: "Give probabilities for related statements.", minutes: 5 },
		{ id: "impossible_question", name: "Knowledge and confidence", about: "Answer 30 questions and say how sure you are.", minutes: 4 },
		{ id: "conditional_forecasting", name: "Conditional forecasting", about: "Make forecasts that depend on other events. Not used in the study, so there is no score.", minutes: 5 }
	] },
	{ title: "Choices and decisions", tasks: [
		{ id: "denominator_neglect_version_A", name: "Lotteries A", about: "Pick one of two lotteries. Each is shown as numbers or as coins.", minutes: 4 },
		{ id: "denominator_neglect_version_B", name: "Lotteries B", about: "Pick one of two lotteries. Each is shown as numbers and coins together.", minutes: 4 },
		{ id: "leapfrog", name: "Leapfrog", about: "Choose between two options whose values keep changing. 200 quick choices after practice.", minutes: 10 },
		{ id: "framing_choices", name: "Framing: choices", about: "Choose between two plans in 14 short problems.", minutes: 6, run: ["admc_rc1", "admc_rc2"] },
		{ id: "framing_ratings", name: "Framing: ratings", about: "Rate 14 short descriptions.", minutes: 6, run: ["admc_a1", "admc_a2"] },
		{ id: "admc_rp", name: "Risk perception", about: "Judge how likely 10 events are over 1 year and over 5 years.", minutes: 3 },
		{ id: "admc_dr", name: "Decision rules", about: "Pick TVs by following the rules each shopper uses.", minutes: 3 }
	] }
];
export const UNAVAILABLE = [
	{ name: "Shipley vocabulary", about: "The questions need the publisher’s permission and are not in the project files." },
	{ name: "Shipley abstraction", about: "The questions need the publisher’s permission and are not in the project files." }
];

export const find_task = id => GROUPS.flatMap(g => g.tasks).find(t => t.id === id);

export function task_url(task) {
	const run = task.run || [task.id];
	const form = ["223301", "33ff78"].find(f => run.every(t => IN_FORM[f].includes(t))) || "223301";
	// A task that belongs to the form keeps the form's own settings, so it gets no setting here
	const others = ALL.flatMap(t => !run.includes(t) ? [`${t}=show,false`] : IN_FORM[form].includes(t) ? [] : [`${t}=show,true`]);
	return `index.html?practice=${task.id}&experiment=sit,true,frm,${form}&${others.join("&")}`;
}
