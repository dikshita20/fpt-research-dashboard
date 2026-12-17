DOCS <- list(
  "Guides" = list("Repository README" = "README.md", "Forecasting data" = "data_forecasting/README.md", "Forecasting codebook" = "data_forecasting/codebook.md",
    "Cognitive task data" = "data_cognitive_tasks/README.md", "Pilot forecasting data" = "data_pilot_forecasting/README.md",
    "Pilot cognitive task data" = "data_pilot_cognitive_tasks/README.md", "Experiment materials" = "materials/README.md"),
  "Original code" = list("Forecasting pipeline" = "data_forecasting/FPT Forecasting.Rmd", "Cognitive task pipeline" = "data_cognitive_tasks/fpt.Rmd",
    "Pilot forecasting pipeline" = "data_pilot_forecasting/FPT Forecasting Pilot.Rmd", "Pilot cognitive task pipeline" = "data_pilot_cognitive_tasks/fpt.Rmd"),
  "This dashboard" = list("How to run and present it" = "dashboard/README.md", "What changed" = "dashboard/docs/CHANGELOG.md", "Test report" = "dashboard/docs/TEST_REPORT.md",
    "Baseline audit" = "dashboard/docs/BASELINE_AUDIT.md", "Architecture" = "dashboard/docs/ARCHITECTURE.md"))

# Citations as given in the repository README.
PAPERS <- list(
  c("The Forecasting Proficiency Test: A General Use Assessment of Forecasting Ability", "Himmelstein, M., Zhu, S. M., Petrov, S., Karger, E., Helmer, J., Livnat, S., Bennett, A., Hedley, P. Tetlock, P. (May 2025)", "https://osf.io/preprints/psyarxiv/a7kdx"),
  c("The Psychometric Properties of Probability and Quantile Forecasts", "Zhu, S. M., Budescu, D., Petrov, N., Karger, E., Himmelstein, M. (May 2025)", "https://osf.io/preprints/psyarxiv/2m4ya"),
  c("Identifying good forecasters via adaptive cognitive tests", "Merkle, E., Petrov, N., Zhu, S. M., Karger, E., Tetlock, P., Himmelstein, M. (November 2024)", "https://arxiv.org/abs/2411.11126"))

docs_ui <- function() tagList(
  page("docs", "Documentation", "The repository's own guides and pipeline code, shown as written, and notes on this dashboard.",
    filters(pick("doc", "Document", DOCS, width = "wide")),
    card(NULL, tags$div(class = "card-top", tags$p(class = "code", textOutput("doc_path", inline = TRUE)), csv_button("doc_dl", "Download file")), uiOutput("doc_body", class = "prose"))),
  page("about", "About FPT", "The Forecasting Proficiency Test measures how well people predict real events.",
    card("The study", tags$p("Participants made forecasts in five waves and completed cognitive tasks in two more. Two groups took part: the general public and superforecasters. Each forecast was scored once the real outcome was known."),
      tags$p("The repository is the central home for the data and materials of Study 2.")),
    card("Papers", tags$ul(class = "papers", lapply(PAPERS, function(p) tags$li(tags$a(href = p[3], target = "_blank", rel = "noopener", p[1]), tags$p(class = "note", p[2]))))),
    card("About this dashboard", tags$p("This is a separate layer for exploring the repository. It reads the original files and never changes them."),
      tags$ul(tags$li("It runs on this computer only. There are no accounts, and the workspaces are not access-controlled."), tags$li("It does not collect survey answers."),
        tags$li("Participants appear only as the anonymous codes used in the repository.")))))

docs_server <- function(input, output, session) {
  path <- reactive({ req(input$doc %in% unlist(DOCS)); input$doc })
  output$doc_path <- renderText(path())
  output$doc_body <- renderUI({
    x <- paste(readLines(repo_path(path()), encoding = "UTF-8", warn = FALSE), collapse = "\n")
    if (grepl("Rmd$", path())) tags$pre(class = "src", tags$code(x)) else md_to_html(x)
  })
  output$doc_dl <- downloadHandler(function() basename(path()), function(file) file.copy(repo_path(path()), file))
}
