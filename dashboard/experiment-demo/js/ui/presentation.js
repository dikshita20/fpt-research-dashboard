/*
 * Presentation layer. It watches what jsPsych puts on the page and
 *   1. names the kind of screen on <body data-screen="...">, so the stylesheet can dress it;
 *   2. adds labels for screen readers;
 *   3. adds the demo and duration notes.
 * It never draws random numbers, starts timers, writes to trial data or touches
 * the size of a stimulus. Removing this file leaves a working experiment.
 */
(function () {
	const config = window.FPT_UI_CONFIG || {};
	const ui = window.FPT_UI = { minutes: null, setSession: info => { Object.assign(ui, info); } };
	const $ = (selector, root = document) => root.querySelector(selector);
	const $$ = (selector, root = document) => Array.from(root.querySelectorAll(selector));
	let ids = 0;

	// The page's <head> ends up empty (see docs), and browsers only look for the tab icon there
	const icon = $("link[rel='icon']");
	if (icon) document.head.appendChild(icon);

	document.body.dataset.surround = config.STIMULUS_SURROUND === "original" ? "original" : "light";
	document.body.dataset.demo = config.DEMO ? "true" : "false";
	document.body.dataset.screen = "loading";

	function screen_type(content) {
		const text = content.textContent;
		if (content.childNodes.length === 0 || text.trim() === "" && !$("canvas, img, input, textarea", content)) return "blank";
		if ($("#exit_button", content)) return "complete";
		if ($("#browser-check-max-size-btn", content)) return "window-size";
		if ($("#myChart", content)) return "chart";
		if ($("#boxes_container", content)) return "boxes";
		if ($("#lotteries_container", content)) return "lottery";
		if ($("#container #stimulus", content)) return "matrix";
		if ($("#task_feedback", content)) return "comments";
		if (content.classList.contains("instructions_width")) return text.includes("Welcome to the study!") ? "welcome" : "text";
		if (text.startsWith("Please wait until your data are saved")) return "saving";
		if ($("form, #jspsych-html-slider-response-wrapper", content)) return "form";
		if ($("#jspsych-html-button-response-stimulus", content)) return "notice";
		return "plain"; // quick key-press trials and their feedback: no panel, so nothing flashes
	}

	const id_of = el => el.id || (el.id = `ui-label-${++ids}`);

	function add_labels(content) {
		$$("input[type='range']", content).forEach(slider => {
			const holder = slider.closest(".slider-labels-container, #iqc_slider_labels_container, #slider_and_labels_container, #jspsych-html-slider-response-wrapper");
			let label = null;
			if (holder) {
				if (holder.id === "iqc_slider_labels_container") label = $("#confidence_question", content);
				else if (holder.id === "slider_and_labels_container") label = $("#question_container", content);
				else if (holder.id === "jspsych-html-slider-response-wrapper") label = $("#jspsych-html-slider-response-stimulus", content);
				else {
					label = holder.previousElementSibling;
					while (label && !label.textContent.trim()) label = label.previousElementSibling;
				}
			}
			if (label) slider.setAttribute("aria-labelledby", id_of(label));
			else slider.setAttribute("aria-label", "Response scale");
		});
		$$("input[type='text'], textarea", content).forEach(field => {
			if (field.labels && field.labels.length) return;
			const question = field.closest(".question_container, .jspsych-survey-text-question")?.querySelector(".question, .jspsych-survey-text")
				|| field.parentElement.previousElementSibling;
			if (question) field.setAttribute("aria-labelledby", id_of(question));
		});
		const canvas = $("#myChart", content);
		if (canvas) {
			canvas.setAttribute("role", "img");
			canvas.setAttribute("aria-label", "Chart of past values. The six blue lines on the right are where predictions are placed with the mouse.");
		}
		$$("img:not([alt])", content).forEach(img => {
			const name = decodeURIComponent(img.getAttribute("src").split("/").pop());
			img.alt = img.closest("#stimulus") ? "Matrix of figures with one missing"
				: img.closest("#answers") ? "Eight answer figures, numbered 1 to 8"
				: img.closest("#labels") ? ""
				: name.startsWith("gl_img") ? "Graph for the questions below" : "Example from the instructions";
		});
		const error = $("#error_text", content);
		if (error) error.setAttribute("role", "alert");
	}

	function note(className, text) {
		const el = document.createElement("p");
		el.className = `ui-note ${className}`;
		el.textContent = text;
		return el;
	}

	function decorate(content, screen) {
		if ($(".ui-note", content)) return;
		if (screen === "welcome") {
			const button = $("#jspsych-instructions-next", content);
			if (button) button.textContent = "Start";
			const title = $(".instructions-title", content);
			if (config.SHOW_DURATION && ui.minutes && title) title.after(note("ui-duration", `Estimated time: about ${ui.minutes} minutes`));
			if (config.DEMO) content.append(note("ui-demo", "This is a demonstration version. Your answers are not sent to the research team."));
		}
		if (screen === "saving" && config.DEMO) content.append(note("ui-demo", "Demonstration version: no data are sent or stored on a server."));
		if (screen === "complete") {
			if (config.DEMO) content.append(note("ui-demo", "This is a demonstration version. Your answers were not sent to the research team."));
			const closing = note("ui-closing", "");
			closing.setAttribute("role", "status");
			content.append(closing);
			$("#exit_button button", content)?.addEventListener("click", () => { closing.textContent = "You can now close this window."; });
		}
	}

	function refresh(content) {
		const screen = screen_type(content);
		if (document.body.dataset.screen !== screen) document.body.dataset.screen = screen;
		if (screen === "blank") return;
		add_labels(content);
		decorate(content, screen);
	}

	function watch_progress() {
		const wrapper = $("#progress-bar-wrapper"), text = $("#progress-text");
		const update = () => wrapper.setAttribute("aria-valuenow", parseInt(text.textContent) || 0);
		new MutationObserver(update).observe(text, { childList: true, characterData: true, subtree: true });
		update();
	}

	function researcher_menu() {
		const toggle = $("#options_toggle");
		if (!toggle) return;
		toggle.addEventListener("keydown", event => {
			if (event.target === toggle && (event.key === "Enter" || event.key === " ")) { event.preventDefault(); toggle.click(); }
		});
		new MutationObserver(() => toggle.setAttribute("aria-expanded", String(!$("#options_container").classList.contains("hidden"))))
			.observe($("#options_container"), { attributes: true, attributeFilter: ["class"] });
	}

	watch_progress();
	researcher_menu();

	const waiting = new MutationObserver(() => {
		const content = $("#jspsych-content");
		if (!content) return;
		waiting.disconnect();
		// direct children only: instruction and trial screens always replace these
		new MutationObserver(() => refresh(content)).observe(content, { childList: true });
		refresh(content);
	});
	waiting.observe($("#jspsych-target"), { childList: true, subtree: true });
})();
