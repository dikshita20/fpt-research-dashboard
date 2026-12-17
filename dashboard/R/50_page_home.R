home_ui <- function() {
  entry <- function(go, icon, title, who, items, cta) page_link(go, class = "entry",
    tags$span(class = "entry-i", icon_svg(icon)), tags$h2(title), tags$p(who),
    tags$ul(lapply(items, tags$li)), tags$span(class = "entry-c", cta))
  tags$section(class = "page home", id = "page-home", `data-title` = "Home", tabindex = "-1",
    tags$div(class = "hero",
      tags$div(class = "hero-t",
        tags$h1("How well can people predict what happens next?"),
        tags$p(class = "lede", "The Forecasting Proficiency Test asked the general public and superforecasters to predict real events, then scored every answer against what happened. Explore the study here."),
        tags$div(class = "row-x", page_link("r-overview", class = "btn-x solid", "Explore the research"), page_link("about", class = "btn-x", "About the study"))),
      tags$figure(class = "hero-c",
        tags$figcaption(tags$strong("US President's approval rating"), tags$span("The typical forecast in each wave, and the real outcome")),
        chart_out("home_chart", 290), page_link("r-quantile", class = "text-link", "See all quantile questions"))),
    tags$h2(class = "sec", "Where would you like to start?"),
    tags$div(class = "entries",
      entry("r-overview", "chart", "Researcher workspace", "For researchers and professors.",
        c("Scores for four kinds of forecast", "Group and wave comparisons", "Cognitive tasks, methods and data export"), "Open researcher workspace"),
      entry("a-overview", "clipboard", "Assistant workspace", "For research assistants.",
        c("How the study is structured", "Sessions, records and data quality", "Every dataset with its field definitions"), "Open assistant workspace"),
      entry("participant", "person", "Participant preview", "For anyone curious about taking part.",
        c("A short walk-through of a survey", "Practice questions only", "Nothing you enter is saved or sent"), "Try the preview")),
    tags$p(class = "note", "These are starting points, not logins. Everything here is open to anyone using this computer."),
    tags$h2(class = "sec", "What the repository holds"), uiOutput("home_stats"))
}

home_server <- function(input, output, session) {
  output$home_chart <- plotly::renderPlotly({
    d <- load_scores("quantile"); d <- d[d$item == "G2006", ]
    s <- typical_quantiles(d); s$cat <- paste("Wave", s$wave); out <- d$resolution_31May2024[1]
    range_chart(s, "Approval rating (%)", line = out, line_label = paste0("Outcome: ", out, "%"),
                outer = "5% to 95% answers", inner = "25% to 75% answers", mid = "50% answer", unit = "%")
  })
  output$home_stats <- renderUI({
    q <- load_scores("quantile"); g <- tapply(q$subject_id, q$group, function(x) length(unique(x)))
    n <- sum(vapply(names(FORMATS), function(f) nrow(load_scores(f)), 0))
    tags$div(class = "stats",
      stat(fmt_int(sum(g)), "Participants scored", sprintf("%s general public, %s superforecasters", fmt_int(g[["reg"]]), g[["sup"]])),
      stat(fmt_int(n), "Scored forecasts", "Across four formats"),
      stat(length(unique(q$item)), "Forecasting questions", "Economy, climate, politics and more"),
      stat(length(unique(MEASURES$task)), "Cognitive tasks", "Most taken in waves 3 and 5"))
  })
}
