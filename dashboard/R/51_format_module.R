# One page per forecast format. The same module serves all four formats, so
# filters, score scales and exports behave identically on each page.

GROUP_CHOICES <- c("Both groups" = "both", stats::setNames(names(GROUPS), GROUPS))

format_ui <- function(fmt) {
  ns <- NS(paste0("fmt_", fmt)); f <- FORMATS[[fmt]]; waves <- sort(unique(load_scores(fmt)$wave))
  left <- c(quantile = "What people predicted", bins = "Where people put their probability",
            binary = "How likely people thought it was", conditional = "What people estimated")[[fmt]]
  note <- c(quantile = "The typical (median) answer at each percentage.", bins = "Average probability given to each answer range.",
            binary = "Share of forecasts in each 10-point band.", conditional = "Estimates for the case that really happened.")[[fmt]]
  page(paste0("r-", fmt), f$title, f$ask,
    callout(tags$strong(paste0("How to read it. ", f$score_name, ": ")), f$read),
    filters(pick(ns("item"), "Question", question_choices(fmt), default_question(fmt), width = "wide"),
      pick(ns("wave"), "Wave", c("All waves" = "all", stats::setNames(waves, paste("Wave", waves)))),
      pick(ns("group"), "Participants", GROUP_CHOICES), pick(ns("scale"), "Score scale", SCALES)),
    uiOutput(ns("question")),
    tags$div(class = "grid2",
      card(left, note = note, uiOutput(ns("key1")), chart_out(ns("answers"), 360)),
      card(f$score_name, note = textOutput(ns("scale_note"), inline = TRUE), KEY_RANGE, chart_out(ns("scores"), 360))),
    card("Individual forecasts", note = "Every column as saved by the original pipeline, limited to your filters.",
      tools = csv_button(ns("csv")), DT::DTOutput(ns("table"))))
}

outcome_text <- function(fmt, q, d) {
  if (fmt == "bins") return(load_bin_labels(q$item)[q$bin])
  if (fmt != "binary") return(paste(fmt_num(q$resolution), q$unit))
  o <- unique(d[, c("wave", ".outcome")]); o <- o[order(o$wave), ]; word <- ifelse(o$.outcome, "Yes", "No")
  if (length(unique(word)) == 1) return(word[1])
  paste(vapply(unique(word), function(w) { v <- o$wave[word == w]; paste0(w, " in wave", if (length(v) > 1) "s", " ", sub(", ([0-9])$", " and \\1", paste(v, collapse = ", ")), ".") }, ""), collapse = " ")
}

answers_chart <- function(fmt, d, q) {
  unit_out <- paste("Outcome", fmt_num(q$resolution)); by_group <- split(d, droplevels(d$.group))
  if (fmt == "quantile") {
    s <- typical_quantiles(d); s$cat <- paste("Wave", s$wave)
    return(range_chart(s, paste0("Forecast (", q$unit, ")"), q$resolution, unit_out, "5% to 95% answers", "25% to 75% answers", "50% answer"))
  }
  if (fmt == "conditional") {
    s <- summarise_range(d, "forecast", c(".group", "wave")); s$cat <- paste("Wave", s$wave)
    return(range_chart(s, paste0("Estimate (", q$unit, ")"), q$resolution, unit_out, "Middle 80% of estimates"))
  }
  if (fmt == "bins") {
    lab <- load_bin_labels(q$item); lab[q$bin] <- paste0("<b>Outcome: ", lab[q$bin], "</b>")
    a <- do.call(rbind, lapply(by_group, function(e) data.frame(cat = lab, .group = as.character(e$.group[1]),
      value = 100 * vapply(as.character(1:5), function(k) mean(e[[k]]), 0))))
    a$tip <- sprintf("<b>%.1f%%</b> average probability<br>%s<br>%s", a$value, a$.group, gsub("</?b>", "", a$cat))
    return(bar_chart(a, horizontal = TRUE, x = "Average probability"))
  }
  br <- seq(0, 100, 10); lab <- paste0(br[-11], "–", br[-1])
  a <- do.call(rbind, lapply(by_group, function(e) {
    k <- as.integer(table(cut(e$forecast, br, include.lowest = TRUE)))
    data.frame(cat = lab, .group = as.character(e$.group[1]), n = k, value = 100 * k / nrow(e))
  }))
  a$tip <- sprintf("<b>%.1f%%</b> of %s forecasts<br>Said %s%%<br>%s forecasts", a$value, tolower(a$.group), a$cat, fmt_int(a$n))
  bar_chart(a, x = "Stated probability (%)")
}

format_server <- function(fmt, jump) moduleServer(paste0("fmt_", fmt), function(input, output, session) {
  f <- FORMATS[[fmt]]
  observeEvent(jump(), { j <- jump(); if (identical(j$fmt, fmt)) updateSelectInput(session, "item", selected = j$item) }, ignoreInit = TRUE)

  rows <- reactive({
    req(input$item, input$wave, input$group)
    d <- load_scores(fmt); d <- d[d$item == input$item, ]
    if (input$wave != "all") d <- d[d$wave == as.numeric(input$wave), ]
    if (input$group != "both") d <- d[d$group == input$group, ]
    validate(need(nrow(d) > 0, "No forecasts match these filters. Try another wave or group.")); d
  })
  info <- reactive({ q <- load_questions(); q[q$item == input$item, ] })

  output$question <- renderUI({
    q <- info(); d <- rows()
    group_stat <- function(g) { v <- d$.raw[d$group == g]; if (length(v)) stat(fmt_num(stats::median(v)), paste0(GROUPS[[g]], ", median score"), paste(fmt_int(length(v)), "forecasts")) }
    tags$div(class = "qcard",
      tags$div(class = "qtext", tags$p(class = "code", paste0("Question ", q$item, ", set ", q$form)),
        tags$p(class = "q", if (fmt == "binary") q$binary_wording else q$wording),
        if (fmt == "conditional") tags$p(class = "note", paste0("Scored for the case where this ", if (isTRUE(binary_outcome(q$item, 2))) "happened: " else "did not happen: ", q$binary_label, "."))),
      tags$div(class = "stats", stat(outcome_text(fmt, q, d), "What happened"), group_stat("reg"), group_stat("sup")))
  })
  output$key1 <- renderUI(switch(fmt,
    quantile = tags$p(class = "key", tags$span(class = "k-dot"), "50% answer", tags$span(class = "k-in"), "25% to 75%", tags$span(class = "k-out"), "5% to 95%"),
    conditional = KEY_RANGE, NULL))
  output$answers <- plotly::renderPlotly(answers_chart(fmt, rows(), info()))
  output$scale_note <- renderText(switch(input$scale,
    raw = if (f$raw_unit == "question") paste0("In the question's unit (", info()$unit, "). Lower is better.") else "From 0 to 2. Lower is better.",
    own = paste0("Each group against its own typical score", if (f$capped) ", capped at 5", ". Do not compare groups on this scale."),
    ref = paste0("Both groups against the general public's typical score", if (f$capped) ", capped at 5", ". Lower is better.")))
  output$scores <- plotly::renderPlotly({
    s <- summarise_range(rows(), paste0(".", input$scale), c(".group", "wave")); s$cat <- paste("Wave", s$wave)
    range_chart(s, if (input$scale == "raw") f$score_name else paste("Standardized", tolower(f$score_name)))
  })
  clean <- reactive({ d <- rows(); d[, !startsWith(names(d), "."), drop = FALSE] })
  output$table <- DT::renderDT(nice_table(clean(), num = c("0.05", "0.25", "0.5", "0.75", "0.95", f$raw, f$own, f$ref)), server = TRUE)
  output$csv <- downloadHandler(function() sprintf("fpt_%s_%s_wave-%s_%s.csv", fmt, input$item, input$wave, input$group),
                                function(file) write_csv_for(clean(), file))
})
