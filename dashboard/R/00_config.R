# Static configuration: paths, colours and the definition of each score.
# Nothing here computes research results.

FPT_ROOT <- normalizePath(Sys.getenv("FPT_ROOT", unset = file.path(getwd(), "..")), winslash = "/", mustWork = TRUE)

PALETTE <- list(
  ivory = "#EFF4EF", sage = "#DCE9E0", mint = "#BFD5CE", powder = "#C7D9E4",
  charcoal = "#29332F", muted = "#5C6B64", line = "#DDE6E0", white = "#FFFFFF",
  reg = "#2F80B0", sup = "#C07A1E", all = "#1B8061"   # checked for colour-blind separation
)

GROUPS <- c(reg = "General public", sup = "Superforecasters")
GROUP_COLOURS <- c("General public" = PALETTE$reg, "Superforecasters" = PALETTE$sup, "All participants" = PALETTE$all)

# One entry per scored forecast format. Column names are those written by the
# original pipeline (data_forecasting/FPT Forecasting.Rmd).
FORMATS <- list(
  quantile = list(
    id = "quantile", title = "Quantile forecasts", score_name = "S-score",
    file = "data_forecasting/processed_data/scores_quantile.csv",
    raw = "total_score", own = "sscore_standardized", ref = "sscore_standardized_to_reg",
    raw_unit = "question", capped = TRUE,
    ask = "Participants gave five numbers: the values they thought the outcome had a 5%, 25%, 50%, 75% and 95% chance of falling at or below.",
    read = "0 is a perfect score and lower is better. Raw S-scores are in the question's own unit, so compare them only within one question."
  ),
  bins = list(
    id = "bins", title = "Probability forecasts", score_name = "Ordinal Brier score",
    file = "data_forecasting/processed_data/scores_probability with pre-set bins.csv",
    raw = "obscore", own = "obscore_standardized", ref = "obscore_standardized_to_reg",
    raw_unit = "0 to 2", capped = FALSE,
    ask = "Participants spread 100% across five preset answer ranges.",
    read = "Runs from 0 to 2 and lower is better. Probability placed near the correct range costs less than probability placed far from it."
  ),
  binary = list(
    id = "binary", title = "Binary forecasts", score_name = "Brier score",
    file = "data_forecasting/processed_data/scores_binary probability.csv",
    raw = "bscore", own = "bscore_standardized", ref = "bscore_standardized_to_reg",
    raw_unit = "0 to 2", capped = FALSE,
    ask = "Participants gave the chance, from 0% to 100%, that an event would happen.",
    read = "Runs from 0 to 2 and lower is better. Always answering 50% scores 0.5."
  ),
  conditional = list(
    id = "conditional", title = "Conditional forecasts", score_name = "Absolute error",
    file = "data_forecasting/processed_data/scores_conditional.csv",
    raw = "diff", own = "diff_standardized", ref = "diff_standardized_to_reg",
    raw_unit = "question", capped = TRUE,
    ask = "Participants gave one best estimate, assuming a related yes/no event had turned out a certain way. Only the estimate for what really happened is scored.",
    read = "The distance between the estimate and the outcome. 0 is perfect and lower is better. It is in the question's own unit, so compare it only within one question."
  )
)

SCALES <- c("Raw score" = "raw", "Standardized within own group" = "own", "Standardized to the general public" = "ref")

# Cognitive measures in the convenience datasets. Directions follow the scoring
# code in data_cognitive_tasks/fpt.Rmd.
MEASURES <- read.table(header = TRUE, sep = "|", strip.white = TRUE, stringsAsFactors = FALSE, quote = "", text = "
id | task | label | direction | what
leapfrog_optimal_choice_mean | Leapfrog | Best choices made | higher | Share of trials where the participant picked the option with the higher reward.
dn_version_A_correct_mean | Denominator neglect | Correct choices, version A | higher | Share of lottery choices that had the better odds. Each lottery shown as text or as an array.
dn_version_B_correct_mean | Denominator neglect | Correct choices, version B | higher | Share of lottery choices that had the better odds. Each lottery shown as both text and an array.
gl_correct_mean | Graph literacy | Correct answers | higher | Share of 13 questions about reading graphs answered correctly.
impossible_question_GK_mean_correct | Impossible question | Correct general knowledge answers | higher | Share of 24 general knowledge questions answered correctly.
impossible_question_IQ_mean_correct | Impossible question | Impossible questions spotted | higher | Share of 6 unanswerable questions identified as unanswerable.
impossible_question_GK_calibration | Impossible question | Confidence minus accuracy | zero | Average confidence minus share correct. Above 0 is overconfident and below 0 is underconfident.
time_series_mse_mean | Time series | Prediction error | lower | Mean squared error when extending a plotted series. The vertical axis is scaled 0 to 1.
bayesian_update_easy_mean | Bayesian update | Updating error, easy version | lower | Distance between the stated and the ideal log-odds after each draw.
bayesian_update_hard_mean | Bayesian update | Updating error, hard version | lower | Distance between the stated and the ideal log-odds after each draw.
crt_correct_mean | Cognitive reflection | Correct answers | higher | Share of 7 questions with a tempting wrong answer that were answered correctly.
number_series_correct_mean | Number series | Correct answers | higher | Share of 9 number sequences completed correctly.
cfs_score_mean | Coherence forecasting | Coherence score | higher | How well a set of related probability estimates fit together.
raven_correct_mean | Raven matrices | Correct answers | higher | Share of visual pattern puzzles solved.
shipley_vocab_mean | Shipley vocabulary | Correct answers | higher | Share of 40 vocabulary items answered correctly.
shipley_abstraction_score_mean | Shipley abstraction | Correct answers | higher | Share of 25 abstraction items answered fully correctly.
berlin_numeracy_score_sum | Berlin numeracy | Correct answers | higher | Share of 4 numeracy questions answered correctly. The column name says sum but the code divides by 4.
resistance_to_framing_score_mean | Decision competence (ADMC) | Framing inconsistency | lower | Average difference between answers to the same problem worded two ways.
risk_perception_prop_consistent | Decision competence (ADMC) | Consistent risk judgments | higher | Share of paired risk judgments that agree with each other.
dr_score_mean | Decision competence (ADMC) | Decision rules applied | higher | Share of decision rule problems answered correctly.
")
MEASURES$name <- paste0(MEASURES$task, ": ", tolower(substr(MEASURES$label, 1, 1)), substring(MEASURES$label, 2))
DIRECTION_TEXT <- c(higher = "Higher is better", lower = "Lower is better", zero = "Closer to 0 is better")
