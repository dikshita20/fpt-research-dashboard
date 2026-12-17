FORMAT_CHOICES <- stats::setNames(names(FORMATS), vapply(FORMATS, `[[`, "", "title"))

researcher_ui <- function() tagList(
  page("r-overview", "Research overview", "What was asked, who answered and how each answer was scored.",
    uiOutput("ro_stats"), tags$h2(class = "sec", "Four ways of asking"),
    tags$p(class = "note", "Each format has its own score. The scores measure different things, so they are never combined here."),
    uiOutput("ro_formats"),
    tags$div(class = "grid2",
      card("Forecasts in each wave", note = "Scored forecasts by format. A dash means the format was not scored in that wave.", DT::DTOutput("ro_waves")),
      card("Two groups", uiOutput("ro_groups")))),

  page("r-performance", "Forecasting performance", "Every question in one table. Select a row to open that question.",
    filters(pick("rp_fmt", "Forecast format", FORMAT_CHOICES), pick("rp_wave", "Wave", c("All waves" = "all"))),
    uiOutput("rp_note"), card("Median score by question", tools = csv_button("rp_csv"), DT::DTOutput("rp_table"))),

  lapply(names(FORMATS), format_ui),

  page("r-groups", "Compare groups", "The general public and superforecasters on one shared scale.",
    callout(tags$strong("About this scale. "), "Scores are standardized to the general public, using the column the original pipeline provides for this purpose. Lower is better. These are descriptions, not significance tests."),
    filters(pick("rg_fmt", "Forecast format", FORMAT_CHOICES), pick("rg_wave", "Wave", c("All waves" = "all"))), uiOutput("rg_stats"),
    card("Score range by wave", KEY_RANGE, chart_out("rg_wave_chart", 360)),
    card("Median score by question", note = "Questions at the top have the largest gap in favor of superforecasters.", uiOutput("rg_plot_box")),
    card("The numbers", tools = csv_button("rg_csv"), DT::DTOutput("rg_table"))),

  page("r-waves", "Compare waves", "How scores on the same question differed from wave to wave.",
    callout(tags$strong("Before comparing. "), "Different participants saw a question in each wave, because question sets rotated. Later waves were also closer to the outcome. Standardized scores are reset within each wave, so this page uses raw scores."),
    filters(pick("rw_fmt", "Forecast format", FORMAT_CHOICES), pick("rw_item", "Question", question_choices("quantile"), default_question("quantile"), width = "wide"), pick("rw_group", "Participants", GROUP_CHOICES)),
    card("Median raw score by wave", note = textOutput("rw_note", inline = TRUE),
      tags$p(class = "key", tags$span(class = "k-ln"), "Median", tags$span(class = "k-v"), "Middle 50%"), chart_out("rw_chart", 380)),
    card("All questions", note = "Median raw score. Compare along a row, not down a column, because units differ.", tools = csv_button("rw_csv"), DT::DTOutput("rw_table"))),

  page("r-cognitive", "Cognitive tasks", "Scores on the tasks taken alongside the forecasting surveys.",
    filters(pick("rc_study", "Study", c("Main study" = "main", "Pilot study" = "pilot")), pick("rc_measure", "Measure", stats::setNames(MEASURES$id, MEASURES$name), width = "wide")),
    uiOutput("rc_info"), card("How scores are spread", note = "Share of people in each score band.", chart_out("rc_chart", 420)),
    card("All measures", note = "Median per participant. Each measure has its own scale and direction.", tools = csv_button("rc_csv"), DT::DTOutput("rc_table"))),

  page("r-pilot", "Pilot study", "The 2023 pilot tried several ways of asking for quantile forecasts.",
    filters(pick("pi_by", "Compare by", c("Answer layout" = "Format", "Question framing" = "Frame", "Order of percentages" = "qorder")), pick("pi_item", "Question", c("All questions" = "all"), width = "wide")),
    uiOutput("pi_stats"),
    tags$div(class = "grid2",
      card("Standardized S-score", note = "Lower is better. Capped at 5.", KEY_RANGE, chart_out("pi_scores", 300)),
      card("Consistency between formats", note = "Kendall's tau between quantile and probability answers, wave 0. 1 is fully consistent.", KEY_RANGE, chart_out("pi_tau", 300))),
    card("Pilot scores", tools = csv_button("pi_csv"), DT::DTOutput("pi_table"))),

  page("r-explorer", "Data explorer", "Open any dataset in the repository, filter it and export what you need.",
    filters(pick("ex_set", "Dataset", c("Loading" = ""), width = "wide"), pick("ex_cols", "Columns", c("First 12 columns" = "few", "All columns" = "all"))),
    uiOutput("ex_info"),
    card("Rows", note = "Filter with the boxes under each column name.",
      tools = tags$div(class = "row-x", csv_button("ex_csv", "Download filtered rows"), csv_button("ex_orig", "Download original file")), DT::DTOutput("ex_table"))),

  page("r-methods", "Scoring methods", "How each score is calculated. The code shown is read directly from the original pipeline.", uiOutput("me_body"))
)
