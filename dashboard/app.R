# FPT Research dashboard. Start it with Start-FPT-Dashboard.bat.
# Files in R/ are sourced by Shiny automatically, in name order.
suppressPackageStartupMessages({ library(shiny); library(dplyr) })

options(shiny.sanitize.errors = TRUE)
addResourcePath("original-experiment", file.path(FPT_ROOT, "materials"))
if (dir.exists("experiment-demo")) addResourcePath("redesigned-experiment", normalizePath("experiment-demo"))

search_index <- function() {
  pages <- unlist(lapply(NAV, function(n) if (is.null(n$pages)) list(list(t = n$title, k = "Page", go = n$id)) else
    lapply(n$pages, function(p) list(t = p[2], k = n$title, go = p[1]))), recursive = FALSE)
  each <- function(d, f) lapply(seq_len(nrow(d)), function(i) f(d[i, ]))
  q <- load_questions(); ct <- load_catalog()
  jsonlite::toJSON(auto_unbox = TRUE, c(pages,
    each(q, function(r) list(t = r$label, k = paste("Quantile question", r$item), go = "r-quantile", fmt = "quantile", item = r$item)),
    each(q[!is.na(q$binary_label), ], function(r) list(t = r$binary_label, k = paste("Binary question", r$item), go = "r-binary", fmt = "binary", item = r$item)),
    each(MEASURES, function(r) list(t = r$name, k = "Cognitive measure", go = "r-cognitive", measure = r$id)),
    each(ct, function(r) list(t = r$name, k = paste(r$study, "dataset"), go = "r-explorer", set = r$path))))
}
asset <- function(f) paste0(f, "?v=", as.integer(file.info(file.path("www", f))$mtime))

ui <- function(request) bootstrapPage(
  theme = bslib::bs_theme(version = 5), title = "FPT Research", lang = "en",
  tags$head(tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"), tags$link(rel = "icon", href = "favicon.svg", type = "image/svg+xml"),
    tags$link(rel = "stylesheet", href = asset("style.css")), tags$script(src = asset("app.js"), defer = NA), tags$script(src = asset("preview.js"), defer = NA)),
  tags$script(type = "application/json", id = "search-data", HTML(gsub("<", "\\u003c", search_index(), fixed = TRUE))),
  tags$a(class = "skip", href = "#main", "Skip to content"),
  tags$div(id = "shell", sidebar_ui(), tags$div(id = "scrim"),
    tags$div(class = "body",
      tags$header(class = "top",
        tags$button(type = "button", id = "menu", class = "icon-b", `aria-label` = "Open menu", `aria-expanded` = "false", icon_svg("menu")),
        tags$nav(id = "crumbs", `aria-label` = "Breadcrumb"),
        tags$button(type = "button", id = "open-search", class = "search-b", icon_svg("search"), tags$span("Search"), tags$kbd("Ctrl K"))),
      tags$main(id = "main", home_ui(), researcher_ui(), assistant_ui(), participant_ui(), docs_ui(),
        page("404", "Page not found", "That address does not match a page in this dashboard.", page_link("home", class = "btn-x solid", "Go to the home page"))))),
  tags$dialog(id = "search", `aria-label` = "Search",
    tags$input(type = "search", id = "q", placeholder = "Search pages, questions, measures and datasets", `aria-label` = "Search", autocomplete = "off"), tags$ul(id = "hits")),
  tags$div(id = "lost", role = "alert", tags$div(tags$strong("The dashboard has stopped"), tags$p("Start it again with Start-FPT-Dashboard, then reload this page."),
    tags$button(type = "button", class = "btn-x solid", onclick = "location.reload()", "Reload")))
)

server <- function(input, output, session) {
  jump <- reactiveVal(NULL)   # a question to open on one of the format pages
  go <- function(page, target = NULL) {
    if (!is.null(target)) jump(c(target, t = as.numeric(Sys.time())))
    session$sendCustomMessage("go", page)
  }
  observeEvent(input$hit, {
    h <- input$hit
    if (!is.null(h$item)) jump(list(fmt = h$fmt, item = h$item, t = as.numeric(Sys.time())))
    if (!is.null(h$measure)) updateSelectInput(session, "rc_measure", selected = h$measure)
    if (!is.null(h$set)) updateSelectInput(session, "ex_set", selected = h$set)
  })
  home_server(input, output, session)
  researcher_server(input, output, session, jump, go)
  assistant_server(input, output, session, go)
  docs_server(input, output, session)
}

shinyApp(ui, server)
