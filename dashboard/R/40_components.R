# Navigation map and shared interface pieces.

NAV <- list(
  list(id = "home", title = "Home", icon = "home"),
  list(id = "researcher", title = "Researcher workspace", icon = "chart", pages = list(
    c("r-overview", "Research overview"), c("r-performance", "Forecasting performance"), c("r-quantile", "Quantile forecasts"),
    c("r-bins", "Probability forecasts"), c("r-binary", "Binary forecasts"), c("r-conditional", "Conditional forecasts"),
    c("r-groups", "Compare groups"), c("r-waves", "Compare waves"), c("r-cognitive", "Cognitive tasks"),
    c("r-pilot", "Pilot study"), c("r-explorer", "Data explorer"), c("r-methods", "Scoring methods"))),
  list(id = "assistant", title = "Assistant workspace", icon = "clipboard", pages = list(
    c("a-overview", "Study structure"), c("a-sessions", "Sessions and records"), c("a-quality", "Data quality"), c("a-datasets", "Datasets and fields"))),
  list(id = "participant", title = "Participant preview", icon = "person"),
  list(id = "docs", title = "Documentation", icon = "book"),
  list(id = "about", title = "About FPT", icon = "info")
)

icon_svg <- function(name) {
  d <- c(home = "M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z", chart = "M4 20V4M4 20h16M8 16v-4M12 16V8M16 16v-6",
         clipboard = "M9 4h6v3H9zM9 5.5H6a1 1 0 0 0-1 1V20a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V6.500a1 1 0 0 0-1-1h-3M8.500 12.500l2 2 4-4", person = "M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4.500 21c.6-4 3.500-6 7.500-6s6.900 2 7.500 6",
         book = "M5 4h10a3 3 0 0 1 3 3v13H8a3 3 0 0 1-3-3zM5 17a3 3 0 0 1 3-3h10", info = "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 11v5M12 8v.01", search = "M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM16 16l4.500 4.500", menu = "M4 7h16M4 12h16M4 17h16")
  HTML(sprintf('<svg viewBox="0 0 24 24" aria-hidden="true" class="ico"><path d="%s"/></svg>', d[[name]]))
}

page_link <- function(id, ..., class = NULL) tags$a(href = paste0("#", id), `data-go` = id, class = class, ...)

sidebar_ui <- function() tags$nav(class = "side", id = "side", `aria-label` = "Main",
  page_link("home", class = "brand", tags$span(class = "mark", HTML('<svg viewBox="0 0 32 32" aria-hidden="true"><path d="M4 26C10 26 11 8 16 8s6 18 12 18" fill="none" stroke="currentColor" stroke-width="2.600" stroke-linecap="round"/><path d="M16 4v24" stroke="currentColor" stroke-width="1.400" stroke-dasharray="2 3"/></svg>')), tags$span("FPT Research")),
  tags$ul(class = "nav-top", lapply(NAV, function(n) {
    first <- if (is.null(n$pages)) n$id else n$pages[[1]][1]
    tags$li(`data-section` = n$id, page_link(first, class = "nav-main", icon_svg(n$icon), tags$span(n$title)),
      if (!is.null(n$pages)) tags$ul(class = "nav-sub", lapply(n$pages, function(p) tags$li(page_link(p[1], p[2])))))
  })),
  tags$p(class = "side-note", "Runs on this computer only. Research files are never changed.")
)

page <- function(id, title, intro = NULL, ..., wide = FALSE) tags$section(class = paste("page", if (wide) "wide"), id = paste0("page-", id), `data-title` = title, tabindex = "-1",
  tags$header(class = "page-head", tags$h1(title), if (!is.null(intro)) tags$p(class = "lede", intro)), ...)

card <- function(title = NULL, ..., note = NULL, tools = NULL, class = NULL) tags$div(class = paste("card-x", class),
  if (!is.null(title)) tags$div(class = "card-top", tags$div(tags$h2(title), if (!is.null(note)) tags$p(class = "note", note)), tools), ...)

filters <- function(...) tags$div(class = "filters", role = "group", `aria-label` = "Filters", ...)
pick <- function(id, label, choices, selected = NULL, width = NULL) tags$div(class = paste("f", width), selectInput(id, label, choices, selected = selected, selectize = length(unlist(choices)) > 12, width = "100%"))
stat <- function(value, label, sub = NULL) tags$div(class = "stat", tags$div(class = "stat-l", label), tags$div(class = paste("stat-v", if (nchar(value) > 16) "long"), value), if (!is.null(sub)) tags$div(class = "stat-s", sub))
callout <- function(..., kind = "info") tags$div(class = paste("callout", kind), ...)
chart_out <- function(id, h = 340) tags$div(class = "chart", plotly::plotlyOutput(id, height = paste0(h, "px")))
csv_button <- function(id, label = "Download CSV") downloadButton(id, label, icon = NULL, class = "btn-x")

KEY_RANGE <- tags$p(class = "key", tags$span(class = "k-dot"), "Median", tags$span(class = "k-in"), "Middle 50%", tags$span(class = "k-out"), "Middle 80%")

# Shortens numbers for reading. Downloads keep full precision.
NUM_JS <- htmlwidgets::JS("function(v, type) { if (type !== 'display') return v; if (v === null || v === '') return '<span class=\"na\">\u2013</span>'; var n = Number(v); if (isNaN(n)) return v; return Math.abs(n) >= 1000 ? n.toLocaleString('en-US', { maximumFractionDigits: 0 }) : String(Number(n.toPrecision(4))); }")

nice_table <- function(d, page = 10, select = "none", search = TRUE, filter = "none", order = list(), num = NULL) {
  num <- match(intersect(num, names(d)), names(d)) - 1
  DT::datatable(d, rownames = FALSE, selection = select, filter = filter, class = paste("tbl", if (select == "single") "pickable"), escape = TRUE,
    options = list(pageLength = page, dom = paste0(if (search) "<'t-top'f>", "r<'t-scroll't>", if (search || nrow(d) > page) "<'t-bot'ip>"), order = order, autoWidth = FALSE,
      columnDefs = if (length(num)) list(list(targets = as.list(num), render = NUM_JS)) else list(),
      language = list(search = "", searchPlaceholder = "Search this table", info = "_START_ to _END_ of _TOTAL_", infoEmpty = "No rows", infoFiltered = "(from _MAX_)", emptyTable = "No data matches these filters", zeroRecords = "No rows match this search", paginate = list(previous = "Previous", `next` = "Next"))))
}

write_csv_for <- function(d, file) data.table::fwrite(d[, !startsWith(names(d), "."), drop = FALSE], file)

md_to_html <- function(text) {
  h <- commonmark::markdown_html(text, extensions = TRUE)
  h <- gsub('<a href="(?!https?://)[^"]*">(.*?)</a>', "\\1", h, perl = TRUE)     # repository-relative links do not resolve here
  h <- gsub("<p>(<img [^>]*>\\s*)+</p>", "", h)                                         # nor do images
  HTML(gsub('<a href="http', '<a target="_blank" rel="noopener" href="http', h))
}
