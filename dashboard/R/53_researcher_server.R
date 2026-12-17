# Shows a function exactly as written in the original pipeline.
rmd_function <- function(rel, start) {
  x <- readLines(repo_path(rel), encoding = "UTF-8", warn = FALSE)
  i <- grep(start, x, fixed = TRUE)[1]; j <- i + which(grepl("^}", x[i:length(x)]))[1] - 1
  paste(x[i:j], collapse = "\n")
}
wave_options <- function(fmt) { w <- sort(unique(load_scores(fmt)$wave)); c("All waves" = "all", stats::setNames(w, paste("Wave", w))) }
valid_wave <- function(fmt, w) if (!is.null(w) && w %in% wave_options(fmt)) w else "all"
in_wave <- function(d, w) if (w == "all") d else d[d$wave == as.numeric(w), ]

researcher_server <- function(input, output, session, jump, go) {
  for (f in names(FORMATS)) local({ k <- f; format_server(k, jump) })

  # ---- Overview
  output$ro_stats <- renderUI({
    q <- load_scores("quantile")
    tags$div(class = "stats", stat(fmt_int(length(unique(q$subject_id))), "Participants", "All finished wave 7"),
      stat(length(unique(q$item)), "Questions", "Six sets of six"), stat(length(unique(q$wave)), "Forecasting waves", "1, 2, 4, 6 and 7"), stat("2", "Cognitive waves", "3 and 5"))
  })
  output$ro_formats <- renderUI(tags$div(class = "fmts", lapply(unname(FORMATS), function(f) {
    d <- load_scores(f$id)
    page_link(paste0("r-", f$id), class = "fmt", tags$h3(f$title), tags$p(f$ask),
      tags$dl(tags$dt("Score"), tags$dd(f$score_name), tags$dt("Best score"), tags$dd("0, lower is better"),
              tags$dt("Forecasts"), tags$dd(fmt_int(nrow(d))), tags$dt("Questions"), tags$dd(length(unique(d$item)))))
  })))
  output$ro_waves <- DT::renderDT({
    w <- c(1, 2, 4, 6, 7)
    t <- do.call(rbind, lapply(unname(FORMATS), function(f) {
      n <- as.integer(table(factor(load_scores(f$id)$wave, w)))
      as.data.frame(as.list(c(f$title, ifelse(n == 0, "–", fmt_int(n)))), col.names = c("Format", paste("Wave", w)), check.names = FALSE)
    }))
    nice_table(t, search = FALSE)
  })
  output$ro_groups <- renderUI({
    q <- load_scores("quantile"); g <- tapply(q$subject_id, q$group, function(x) length(unique(x)))
    cell <- range(table(q$item[q$group == "sup"], q$wave[q$group == "sup"])[unique(cbind(q$item, q$wave))])
    one <- function(k, t) tags$div(class = "gdef", tags$span(class = paste("dot", k)), tags$div(tags$strong(paste0(GROUPS[[k]], ", ", fmt_int(g[[k]]))), tags$p(t)))
    tagList(one("reg", "Recruited online. Only people who finished all the waves are included."), one("sup", "People with a record of highly accurate forecasting."),
      tags$p(class = "note", sprintf("The superforecaster group is small. In a single wave, between %d and %d of them answered any one question.", cell[1], cell[2])))
  })

  # ---- Performance by question
  observeEvent(input$rp_fmt, updateSelectInput(session, "rp_wave", choices = wave_options(input$rp_fmt), selected = valid_wave(input$rp_fmt, input$rp_wave)))
  perf <- reactive({
    s <- question_summary(input$rp_fmt, valid_wave(input$rp_fmt, input$rp_wave)); s <- s[order(s$label), ]
    d <- data.frame(Question = s$label, Code = s$item, Forecasts = s$forecasts)
    if (FORMATS[[input$rp_fmt]]$raw_unit == "question") d$Unit <- s$unit
    d[["General public"]] <- s$raw_reg; d[["Superforecasters"]] <- s$raw_sup; d
  })
  output$rp_note <- renderUI({ f <- FORMATS[[input$rp_fmt]]; callout(tags$strong(paste0(f$score_name, ". ")), f$read) })
  output$rp_table <- DT::renderDT(nice_table(perf(), page = 40, select = "single", num = c("Forecasts", unname(GROUPS))), server = TRUE)
  observeEvent(input$rp_table_rows_selected, {
    item <- perf()$Code[input$rp_table_rows_selected]
    go(paste0("r-", input$rp_fmt), list(fmt = input$rp_fmt, item = item)); DT::selectRows(DT::dataTableProxy("rp_table"), NULL)
  })
  output$rp_csv <- downloadHandler(function() paste0("fpt_medians_", input$rp_fmt, "_wave-", input$rp_wave, ".csv"), function(file) data.table::fwrite(perf(), file))

  # ---- Groups
  observeEvent(input$rg_fmt, updateSelectInput(session, "rg_wave", choices = wave_options(input$rg_fmt), selected = valid_wave(input$rg_fmt, input$rg_wave)))
  grp <- reactive(in_wave(load_scores(input$rg_fmt), valid_wave(input$rg_fmt, input$rg_wave)))
  grp_q <- reactive(question_summary(input$rg_fmt, valid_wave(input$rg_fmt, input$rg_wave)))
  output$rg_stats <- renderUI({
    d <- grp(); q <- grp_q(); m <- tapply(d$.ref, d$group, stats::median)
    tags$div(class = "stats", stat(fmt_num(m[["reg"]]), "General public, median", paste(fmt_int(sum(d$group == "reg")), "forecasts")),
      stat(fmt_num(m[["sup"]]), "Superforecasters, median", paste(fmt_int(sum(d$group == "sup")), "forecasts")),
      stat(sprintf("%d of %d", sum(q$ref_sup < q$ref_reg), nrow(q)), "Questions where superforecasters had the better median"))
  })
  output$rg_wave_chart <- plotly::renderPlotly({
    s <- summarise_range(grp(), ".ref", c(".group", "wave")); s$cat <- paste("Wave", s$wave)
    range_chart(s, paste(FORMATS[[input$rg_fmt]]$score_name, "(standardized to the general public)"))
  })
  output$rg_plot_box <- renderUI(chart_out("rg_dumb", 110 + 27 * nrow(grp_q())))
  output$rg_dumb <- plotly::renderPlotly(dumbbell_chart(grp_q(), "Median standardized score"))
  grp_t <- reactive({
    s <- grp_q(); s <- s[order(s$ref_sup - s$ref_reg), ]
    data.frame(Question = s$label, Code = s$item, `General public` = s$ref_reg, Superforecasters = s$ref_sup, Difference = s$ref_sup - s$ref_reg,
               `Public forecasts` = s$n_reg, `Superforecaster forecasts` = s$n_sup, check.names = FALSE)
  })
  output$rg_table <- DT::renderDT(nice_table(grp_t(), num = c(unname(GROUPS), "Difference", "Public forecasts", "Superforecaster forecasts")), server = TRUE)
  output$rg_csv <- downloadHandler(function() paste0("fpt_groups_", input$rg_fmt, "_wave-", input$rg_wave, ".csv"), function(file) data.table::fwrite(grp_t(), file))

  # ---- Waves
  observeEvent(input$rw_fmt, {
    ch <- question_choices(input$rw_fmt)
    updateSelectInput(session, "rw_item", choices = ch, selected = if (isTRUE(input$rw_item %in% ch)) input$rw_item else default_question(input$rw_fmt))
  }, ignoreInit = TRUE)
  output$rw_note <- renderText({
    f <- FORMATS[[input$rw_fmt]]; q <- load_questions()
    paste0(f$score_name, if (f$raw_unit == "question") paste0(", in the question's unit (", q$unit[match(input$rw_item, q$item)], ")") else ", from 0 to 2", ". Lower is better.")
  })
  output$rw_chart <- plotly::renderPlotly({
    d <- load_scores(input$rw_fmt); d <- d[d$item == input$rw_item, ]
    if (input$rw_group != "both") d <- d[d$group == input$rw_group, ]
    req(nrow(d) > 0)   # empty for a moment while the question list updates
    wave_chart(summarise_range(d, ".raw", c(".group", "wave")), FORMATS[[input$rw_fmt]]$score_name)
  })
  wt <- reactive({
    g <- if (input$rw_group == "both") names(GROUPS) else input$rw_group
    do.call(rbind, lapply(g, function(k) { t <- wave_table(input$rw_fmt, k); cbind(t[1:2], Participants = GROUPS[[k]], t[-(1:2)]) }))
  })
  output$rw_table <- DT::renderDT(nice_table(wt(), num = grep("^Wave", names(wt()), value = TRUE)), server = TRUE)
  output$rw_csv <- downloadHandler(function() paste0("fpt_waves_", input$rw_fmt, ".csv"), function(file) data.table::fwrite(wt(), file))

  # ---- Cognitive tasks
  cog <- reactive(load_cognitive(input$rc_study)); mea <- reactive(MEASURES[MEASURES$id == req(input$rc_measure), ])
  output$rc_info <- renderUI({
    d <- cog(); m <- mea(); v <- d[[m$id]]
    tags$div(class = "qcard",
      tags$div(class = "qtext", tags$p(class = "code", m$task), tags$p(class = "q", m$what), tags$p(class = "note", paste0(DIRECTION_TEXT[[m$direction]], ". Column: ", m$id))),
      tags$div(class = "stats", lapply(levels(droplevels(d$.group)), function(g) {
        x <- v[d$.group == g]; stat(if (all(is.na(x))) "No data" else fmt_num(stats::median(x, na.rm = TRUE)), paste0(g, ", median"), sprintf("%s people, %s missing", fmt_int(sum(!is.na(x))), sum(is.na(x))))
      })))
  })
  output$rc_chart <- plotly::renderPlotly({
    d <- cog(); m <- mea(); x <- d[[m$id]]
    validate(need(any(!is.na(x)), "This measure has no scores in this study."))
    distribution_chart(x, d$.group, paste0(m$label, " (", tolower(DIRECTION_TEXT[[m$direction]]), ")"))
  })
  cog_t <- reactive({
    d <- cog()
    out <- data.frame(Task = MEASURES$task, Measure = MEASURES$label, Direction = unname(DIRECTION_TEXT[MEASURES$direction]),
                      Scores = vapply(MEASURES$id, function(k) sum(!is.na(d[[k]])), 0L), row.names = NULL)
    for (g in levels(droplevels(d$.group))) out[[g]] <- unname(vapply(MEASURES$id, function(k) stats::median(d[[k]][d$.group == g], na.rm = TRUE), 0))
    out
  })
  output$rc_table <- DT::renderDT(nice_table(cog_t(), page = 20, search = FALSE, num = c("Scores", unname(GROUPS), "All participants")))
  output$rc_csv <- downloadHandler(function() paste0("fpt_cognitive_medians_", input$rc_study, ".csv"), function(file) data.table::fwrite(cog_t(), file))

  # ---- Pilot
  updateSelectInput(session, "pi_item", choices = {
    i <- unique(load_pilot_scores()$item); l <- question_label(i); o <- order(l)
    c("All questions" = "all", stats::setNames(i[o], ifelse(l[o] == i[o], paste("Question", i[o]), paste0(l[o], " (", i[o], ")"))))
  })
  pilot_rows <- function(d) if (input$pi_item == "all") d else d[d$item == input$pi_item, ]
  pilot_chart <- function(d, value, axis) {
    validate(need(nrow(d) > 0, "There is no pilot data for this question."))
    d$.group <- "All participants"; s <- summarise_range(d, value, c(".group", input$pi_by)); x <- as.character(s[[input$pi_by]])
    s$cat <- paste0(toupper(substr(x, 1, 1)), substring(x, 2)); range_chart(s, axis)
  }
  output$pi_stats <- renderUI({
    d <- pilot_rows(load_pilot_scores()); t <- pilot_rows(load_pilot_consistency())
    tags$div(class = "stats", stat(fmt_int(length(unique(d$subject_id))), "Participants"), stat(fmt_int(nrow(d)), "Scored quantile forecasts", "Waves 0 and 1"), stat(fmt_int(nrow(t)), "Consistency scores", "Wave 0 only"))
  })
  output$pi_scores <- plotly::renderPlotly(pilot_chart(pilot_rows(load_pilot_scores()), "sscore_standardized", "Standardized S-score"))
  output$pi_tau <- plotly::renderPlotly(pilot_chart(pilot_rows(load_pilot_consistency()), "tau", "Kendall's tau"))
  output$pi_table <- DT::renderDT(nice_table(pilot_rows(load_pilot_scores()), num = c("0.05", "0.25", "0.5", "0.75", "0.95", "total_score", "sscore_standardized")), server = TRUE)
  output$pi_csv <- downloadHandler("fpt_pilot_scores.csv", function(file) data.table::fwrite(pilot_rows(load_pilot_scores()), file))

  # ---- Explorer
  ct <- load_catalog()
  updateSelectInput(session, "ex_set", choices = lapply(split(ct, factor(ct$study, unique(ct$study))), function(x) stats::setNames(as.list(x$path), x$name)), selected = FORMATS$quantile$file)
  ex <- reactive({ req(input$ex_set %in% ct$path); load_dataset(input$ex_set) })
  output$ex_info <- renderUI({
    d <- ex(); r <- ct[ct$path == input$ex_set, ]
    tags$div(class = "qcard one", tags$div(class = "qtext", tags$p(class = "code", r$path), tags$p(class = "q", r$about),
      tags$p(class = "note", sprintf("%s rows, %s columns, %.1f MB. %s", fmt_int(nrow(d)), ncol(d), r$size_mb, if (grepl("Final\\.csv$", r$path)) "The first two rows are Qualtrics headers, not responses." else ""))))
  })
  output$ex_table <- DT::renderDT({ d <- ex(); nice_table(if (input$ex_cols == "few" && ncol(d) > 12) d[, 1:12] else d, page = 15, filter = "top") }, server = TRUE)
  output$ex_csv <- downloadHandler(function() paste0("filtered_", basename(input$ex_set)), function(file) {
    i <- input$ex_table_rows_all; d <- ex(); data.table::fwrite(if (is.null(i)) d else d[i, , drop = FALSE], file)
  })
  output$ex_orig <- downloadHandler(function() basename(input$ex_set), function(file) { req(input$ex_set %in% ct$path); file.copy(repo_path(input$ex_set), file) })

  # ---- Methods
  output$me_body <- renderUI({
    src <- function(s) tags$details(tags$summary("Show the original code"), tags$pre(tags$code(rmd_function("data_forecasting/FPT Forecasting.Rmd", s))))
    m <- function(title, formula, ...) card(title, tags$p(class = "formula", HTML(formula)), ...)
    tagList(
      tags$div(class = "grid2",
        m("S-score (quantile forecasts)", "p &times; max(outcome &minus; forecast, 0) + (1 &minus; p) &times; max(forecast &minus; outcome, 0)",
          tags$p("Worked out for each of the five percentages p, then added up. 0 is perfect. The result is in the question's own unit."), src("sscore <- function")),
        m("Ordinal Brier score (probability forecasts)", "average over the 4 range boundaries of 2 &times; (cumulative probability &minus; cumulative outcome)&sup2;",
          tags$p("Rewards probability placed close to the correct range. Runs from 0 to 2."), src("ord_bs <- function")),
        m("Brier score (binary forecasts)", "2 &times; (probability &minus; outcome)&sup2;", tags$p("The outcome is 1 if the event happened and 0 if not. Runs from 0 to 2. Wave 7 uses its own set of outcomes.")),
        m("Absolute error (conditional forecasts)", "| estimate &minus; outcome |", tags$p("Only the estimate that matches what really happened is scored. The result is in the question's own unit."))),
      card("Standardizing", tags$p("Every score is also saved as (score − average) ÷ standard deviation, for each question in each wave."),
        tags$ul(tags$li(tags$strong("Within own group: "), "uses the average and spread of the participant's own group. Not suitable for comparing groups."),
          tags$li(tags$strong("To the general public: "), "uses the general public's average and spread for superforecasters, so both groups share one scale."),
          tags$li("S-scores and conditional errors use trimmed averages and are limited to the range −5 to 5. The two Brier scores are neither trimmed nor limited.")), src("winsorize <- function")),
      card("What this dashboard adds", tags$p("Charts and tables show medians, averages, percentiles and counts of what the original pipeline already saved. Nothing is re-scored, removed or filled in."),
        tags$p("One display step applies on the shared group scale. The saved public-standardized column is blank for the general public, so their own standardized score is shown there. The two are the same by definition.")),
      card("Points for the research team to check", tags$ul(
        tags$li("The codebook describes trimming to the middle 80%. The code's trimmed average keeps the middle 60%, because it drops 20% from each end. Results follow the code."),
        tags$li("Question M5680 is recorded in MtCO2, but the survey asked for a percentage change. G2341 is recorded as a count, but the survey asked for thousands."),
        tags$li("The Berlin numeracy column is described as a sum, but holds the share correct."))))
  })
}
