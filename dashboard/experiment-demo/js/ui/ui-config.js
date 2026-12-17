/*
 * Presentation settings for the redesigned participant screens.
 * Nothing in this file is read by the tasks, the scoring or the recorded data.
 */
window.FPT_UI_CONFIG = {
	// Shows the "Demo version" label, and a plain note on the first and last screens
	// saying that answers are not sent anywhere. Set to false only once a real,
	// approved data service has replaced js/save_data_json.js.
	DEMO: true,

	// Shows an estimated duration on the first screen. The number is the sum the
	// original code already uses for its progress bar (duration_mins in each task).
	SHOW_DURATION: true,

	// Background behind the four picture-based tasks (forecasting chart, boxes and
	// balls, lottery draw, matrix reasoning).
	//   "light"    - white panel, matches the rest of the redesign
	//   "original" - the same dark grey as the original experiment
	STIMULUS_SURROUND: "light"
};
