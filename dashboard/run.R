# Starts the dashboard at http://127.0.0.1:3838 (this computer only).
# Called by Start-FPT-Dashboard.bat. Use --check to only test the setup.
args <- commandArgs(TRUE)
need <- c("shiny", "bslib", "dplyr", "tidyr", "data.table", "plotly", "DT", "jsonlite", "commonmark", "xml2")
lib <- Sys.getenv("R_LIBS_USER"); if (nzchar(lib)) { dir.create(lib, recursive = TRUE, showWarnings = FALSE); .libPaths(c(lib, .libPaths())) }
miss <- need[!vapply(need, requireNamespace, NA, quietly = TRUE)]
if (length(miss)) {
  cat("Installing", length(miss), "R packages into your personal library. This happens once.\n")
  install.packages(miss, lib = lib, repos = "https://cloud.r-project.org", type = "binary")
  miss <- need[!vapply(need, requireNamespace, NA, quietly = TRUE)]
  if (length(miss)) { cat("These packages could not be installed:", miss, "\n"); quit(status = 1) }
}
if ("--check" %in% args) { cat("Setup is ready.\n"); quit(status = 0) }
here <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1]), winslash = "/")
open_page <- !("--no-browser" %in% args)

# If the dashboard is already running, show it. If another program has the port, use the next one.
answers <- function(p) { con <- try(suppressWarnings(socketConnection("127.0.0.1", p, open = "r+", timeout = 2)), silent = TRUE); if (inherits(con, "try-error")) return(FALSE); close(con); TRUE }
is_ours <- function(p) { x <- try(suppressWarnings(readLines(sprintf("http://127.0.0.1:%d/", p), n = 40, warn = FALSE)), silent = TRUE); is.character(x) && any(grepl("<title>FPT Research</title>", x, fixed = TRUE)) }
options(timeout = 15)
port <- 3838
while (answers(port)) {
  url <- sprintf("http://127.0.0.1:%d", port)
  if (is_ours(port)) { cat("FPT Research is already running at", url, "\n"); if (open_page) utils::browseURL(url); quit(status = 0) }
  cat("Port", port, "is used by another program. Trying the next one.\n"); port <- port + 1
}
cat(sprintf("FPT Research is starting at http://127.0.0.1:%d\nKeep this window open. Close it to stop the dashboard.\n", port))
shiny::runApp(dirname(here), host = "127.0.0.1", port = port, launch.browser = open_page)
