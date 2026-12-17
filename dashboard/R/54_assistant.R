assistant_ui <- function() tagList(
  page("a-overview", "Study structure", "Which waves ran, who saw which questions and what each wave collected.",
    card("The seven waves", uiOutput("ao_waves")),
    card("Question rotation", note = "Each participant was assigned one order. Letters are question sets of six.", DT::DTOutput("ao_rot")),
    card("Questions in each set", note = "Set X was asked only in waves 2, 4 and 6.", DT::DTOutput("ao_items"))),
  page("a-sessions", "Sessions and records", "Cognitive-task sessions, with the detail behind each one. Participant IDs are anonymous codes.",
    filters(pick("as_study", "Study", c("Main study" = "main", "Pilot study" = "pilot")), pick("as_wave", "Wave", c("All waves" = "all")),
      pick("as_status", "Status", c("All sessions" = "all", "Completed" = "yes", "Not completed" = "no"))),
    uiOutput("as_stats"), card("Sessions started per day", chart_out("as_chart", 260)),
    card("Sessions", note = "Select a row to see its record.", tools = csv_button("as_csv"), DT::DTOutput("as_table")), uiOutput("as_detail")),
  page("a-quality", "Data quality", "Checks on the saved data. They only count: no record is changed or left out.",
    card("Checks", DT::DTOutput("aq_checks")),
    card("Missing cognitive scores", tools = tags$div(class = "f inline", selectInput("aq_study", "Study", c("Main study" = "main", "Pilot study" = "pilot"), selectize = FALSE, width = "160px")), DT::DTOutput("aq_missing")),
    card("Issues recorded by the original team", tags$ul(
      tags$li(tags$strong("Denominator neglect, response times. "), "Some were logged wrongly. The pipeline recalculates them from elapsed time."),
      tags$li(tags$strong("Denominator neglect, choice type. "), "Saved incorrectly on the fixed (anchor) forms. Corrected during processing."),
      tags$li(tags$strong("Denominator neglect, version A. "), "Display types were meant to be fixed but behaved more like random ones. Version B is not affected."),
      tags$li(tags$strong("One repeated session. "), "One participant finished both denominator neglect versions twice. Only the first attempt is kept."),
      tags$li(tags$strong("Shipley tasks. "), "Raw answers are withheld for copyright reasons. Only scored data is available.")),
      tags$p(class = "note", "Summarized from data_cognitive_tasks/README.md."))),
  page("a-datasets", "Datasets and fields", "Every CSV table in the repository except the raw session files. Select one to see what its fields mean.",
    card("Datasets", DT::DTOutput("ad_table")), uiOutput("ad_detail"))
)

assistant_server <- function(input, output, session, go) {
  # ---- Structure
  output$ao_waves <- renderUI({
    q <- load_scores("quantile"); s <- load_sessions("main"); s <- s[s$.final & s$completed, ]
    std <- "Quantile, probability, binary"; con <- "Quantile, binary, conditional"; cog <- "Two task forms"
    desc <- c(std, con, cog, con, cog, con, std)
    tagList(tags$ol(class = "waves", lapply(1:7, function(w) {
      is_cog <- w %in% c(3, 5)
      n <- if (is_cog) length(unique(s$subject_id[which(s$wave == w)])) else length(unique(q$subject_id[q$wave == w]))
      tags$li(class = if (is_cog) "cog", tags$span(class = "wn", paste("Wave", w)), tags$strong(if (is_cog) "Cognitive tasks" else "Forecasting"),
        tags$span(desc[w]), tags$span(class = "wc", paste(fmt_int(n), "people")))
    })), tags$p(class = "note", "Counts cover the 1,194 participants who finished wave 7. Wave 0 was a screening survey for the general public, and its forecasts are stored as part of wave 1."))
  })
  output$ao_rot <- DT::renderDT({
    q <- unique(load_scores("quantile")[, c("subject_id", "fcOrder", "wave", "form")])
    t <- q |> dplyr::group_by(fcOrder, wave) |> dplyr::summarise(sets = paste(sort(unique(form)), collapse = " + "), .groups = "drop") |>
      tidyr::pivot_wider(names_from = wave, values_from = sets, names_prefix = "Wave ")
    n <- tapply(q$subject_id, q$fcOrder, function(x) length(unique(x)))
    nice_table(cbind(Order = t$fcOrder, Participants = as.integer(n[t$fcOrder]), as.data.frame(t[-1])), search = FALSE)
  })
  output$ao_items <- DT::renderDT({
    q <- load_questions(); q <- q[order(q$form), ]
    nice_table(data.frame(Set = q$form, Question = q$label, Code = q$item, Outcome = fmt_num(q$resolution), Unit = q$unit, Wording = q$wording), page = 12)
  })

  # ---- Sessions
  observeEvent(input$as_study, {
    w <- sort(unique(stats::na.omit(load_sessions(input$as_study)$wave)))
    updateSelectInput(session, "as_wave", choices = c("All waves" = "all", stats::setNames(w, paste("Wave", w))))
  })
  ses <- reactive({
    d <- load_sessions(input$as_study)
    if (input$as_wave != "all") d <- d[which(d$wave == as.numeric(input$as_wave)), ]
    if (input$as_status != "all") d <- d[d$completed == (input$as_status == "yes"), ]
    d
  })
  output$as_stats <- renderUI({
    d <- ses()
    tags$div(class = "stats", stat(fmt_int(nrow(d)), "Sessions"),
      stat(if (nrow(d)) sprintf("%.0f%%", 100 * mean(d$completed)) else "–", "Completed", paste(fmt_int(sum(d$completed)), "sessions")),
      stat(fmt_int(length(unique(d$subject_id))), "Participants"), stat(fmt_int(count_raw_sessions(input$as_study)), "Raw session files", "In the repository, all waves"))
  })
  output$as_chart <- plotly::renderPlotly({
    d <- ses(); validate(need(nrow(d) > 0, "No sessions match these filters."))
    n <- as.data.frame(table(day = as.Date(d$added_at))); n$day <- as.Date(as.character(n$day))
    plotly::plot_ly(n, x = ~day, y = ~Freq, type = "bar", marker = list(color = PALETTE$all), hovertemplate = "<b>%{y}</b> sessions<br>%{x|%d %b %Y}<extra></extra>") |>
      chart_layout(legend = FALSE) |> plotly::layout(xaxis = list(showgrid = FALSE, tickformat = "%d %b\n%Y"))
  })
  stab <- reactive({
    d <- ses()
    data.frame(Session = d$session_id, Participant = d$subject_id, Group = ifelse(is.na(d$.group), "Not recorded", d$.group), Wave = d$wave, Form = d$form,
      Status = ifelse(d$completed, "Completed", "Not completed"), Started = format(d$added_at, "%Y-%m-%d %H:%M"), `In final sample` = ifelse(d$.final, "Yes", "No"), check.names = FALSE)
  })
  output$as_table <- DT::renderDT(nice_table(stab(), select = "single", order = list(list(6, "asc"))), server = TRUE)
  output$as_csv <- downloadHandler(function() paste0("fpt_sessions_", input$as_study, ".csv"), function(file) data.table::fwrite(stab(), file))
  sel <- reactive({ i <- input$as_table_rows_selected; if (length(i)) ses()[i, ] })
  output$as_detail <- renderUI({
    s <- sel(); if (is.null(s)) return(tags$p(class = "empty", "Select a session above to see its save points, restarts and task versions."))
    v <- load_versions(input$as_study); v <- v[v$session_id == s$session_id, ]
    r <- load_restarts(input$as_study); opened <- sum(r$session_id == s$session_id); raw <- raw_session_file(input$as_study, s$session_id)
    card(paste("Session", s$session_id), note = paste0("Participant ", s$subject_id, if (!is.na(s$.group)) paste0(", ", tolower(s$.group))),
      tools = if (!is.null(raw)) csv_button("as_raw", "Download raw session file"),
      tags$div(class = "stats", stat(if (s$completed) "Completed" else "Not completed", "Status"),
        stat(fmt_num(round(as.numeric(difftime(s$last_accessed, s$added_at, units = "mins")))), "Minutes from start to last activity", "Includes breaks"), stat(opened, "Session openings recorded")),
      tags$div(class = "grid2", tags$div(tags$h3("Save points"), DT::DTOutput("as_cp")),
        tags$div(tags$h3("Task versions"), if (nrow(v)) DT::DTOutput("as_ver") else tags$p(class = "note", "No task versions are recorded for this session."))))
  })
  output$as_cp <- DT::renderDT({
    s <- req(sel()); d <- load_checkpoints(input$as_study); d <- d[d$session_id == s$session_id, ]; d <- d[order(d$data_checkpoint_ind), ]
    nice_table(data.frame(Step = d$data_checkpoint_ind, `Save point` = gsub("_+", " ", d$data_checkpoint), Time = format(d$added_at), check.names = FALSE), page = 8, search = FALSE)
  })
  output$as_ver <- DT::renderDT({
    s <- req(sel()); v <- load_versions(input$as_study); v <- v[v$session_id == s$session_id, ]
    nice_table(data.frame(Task = gsub("_", " ", v$task), Version = ifelse(is.na(v$AIG_version), "Not recorded", ifelse(v$AIG_version == "anchor", "Anchor", "AIG"))), page = 8, search = FALSE)
  })
  output$as_raw <- downloadHandler(function() paste0(sel()$session_id, ".csv"), function(file) file.copy(raw_session_file(input$as_study, sel()$session_id), file))

  # ---- Quality
  output$aq_checks <- DT::renderDT({
    q <- quality_checks(); q$`Share (%)` <- round(100 * q$Count / q$Total, 1)
    nice_table(q[, c("Check", "Count", "Total", "Share (%)", "Note")], search = FALSE, num = c("Count", "Total", "Share (%)"))
  })
  output$aq_missing <- DT::renderDT(nice_table(missing_by_measure(input$aq_study), page = 20, search = FALSE, order = list(list(2, "desc")), num = c("Available", "Missing")))

  # ---- Datasets
  ct <- load_catalog()
  output$ad_table <- DT::renderDT(nice_table(data.frame(Study = ct$study, Dataset = ct$name, Type = ct$kind, Contents = ct$about, `Size (MB)` = round(ct$size_mb, 2), check.names = FALSE), page = 12, select = "single"), server = TRUE)
  ds <- reactive({ i <- input$ad_table_rows_selected; if (length(i)) ct[i, ] })
  output$ad_detail <- renderUI({
    r <- ds(); if (is.null(r)) return(tags$p(class = "empty", "Select a dataset above to see its fields."))
    card(r$name, note = paste0(r$about, ". ", r$path), tools = tags$div(class = "row-x", actionButton("ad_open", "Open in data explorer", class = "btn-x"), csv_button("ad_csv", "Download file")), DT::DTOutput("ad_fields"))
  })
  output$ad_fields <- DT::renderDT(nice_table(load_fields(req(ds())$path), page = 15), server = TRUE)
  observeEvent(input$ad_open, { updateSelectInput(session, "ex_set", selected = ds()$path); go("r-explorer") })
  output$ad_csv <- downloadHandler(function() ds()$name, function(file) file.copy(repo_path(ds()$path), file))
}
