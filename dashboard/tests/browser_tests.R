# Uses the running dashboard in a hidden browser, as a person would.
# Start the dashboard first, then:  Rscript tests/browser_tests.R
suppressPackageStartupMessages({ library(chromote) })
URL <- Sys.getenv("FPT_URL", "http://127.0.0.1:3838/")
DL <- normalizePath(tempfile("fpt_dl"), mustWork = FALSE); dir.create(DL)
b <- ChromoteSession$new(width = 1440, height = 900); bad <- character(); sent <- character()
invisible(b$Runtime$enable()); invisible(b$Network$enable())
invisible(b$Runtime$exceptionThrown(function(m) bad <<- c(bad, m$exceptionDetails$exception$description)))
invisible(b$Network$requestWillBeSent(function(m) sent <<- c(sent, m$request$url)))
invisible(b$Network$webSocketFrameSent(function(m) sent <<- c(sent, m$response$payloadData)))
invisible(b$Browser$setDownloadBehavior("allow", downloadPath = DL))
js <- function(x) b$Runtime$evaluate(x, returnByValue = TRUE, awaitPromise = TRUE)$result$value
run <- function(x) invisible(js(paste0("(()=>{", x, "})()")))
wait <- function(cond, s = 15) { t <- Sys.time(); while (difftime(Sys.time(), t, units = "secs") < s) { if (isTRUE(js(paste0("!!(", cond, ")")))) return(TRUE); Sys.sleep(.15) }; FALSE }
results <- logical()
check <- function(name, ok) { results[[name]] <<- isTRUE(ok); cat(if (isTRUE(ok)) "ok   " else "FAIL ", name, "\n", sep = "") }
# Waits until the server has answered: a change must be followed by a new "idle" event,
# and the page must then stay quiet for a moment.
quiet <- "!document.documentElement.classList.contains('shiny-busy') && !document.querySelector('.page.on .recalculating')"
idle <- function() { for (k in 1:60) { wait(quiet, 20); n <- js("window.__idle||0"); Sys.sleep(.35); if (isTRUE(js(quiet)) && identical(n, js("window.__idle||0"))) break } }
answered <- function(n) invisible(wait(sprintf("(window.__idle||0) > %d", n), 30))
go <- function(id) { run(sprintf("location.hash='%s'", id)); Sys.sleep(.2); idle() }
text <- function(sel) js(sprintf("(document.querySelector('%s')||{}).innerText||''", sel))
pick <- function(id, v) { n <- js("window.__idle||0"); was <- js(sprintf("document.getElementById('%s').value", id)); js(sprintf("(()=>{const e=document.getElementById('%s'); e.selectize ? e.selectize.setValue('%s') : (e.value='%s', $(e).trigger('change'))})()", id, v, v)); if (v != was) answered(n); idle() }
click <- function(sel) invisible(js(sprintf("document.querySelector('%s').click()", sel)))
download <- function(id) { unlink(list.files(DL, full.names = TRUE)); wait(sprintf("!document.getElementById('%s').classList.contains('disabled')", id)); click(paste0("#", id)); for (i in 1:60) { Sys.sleep(.2); f <- list.files(DL, full.names = TRUE); f <- f[grepl("[.]csv$", f)]; if (length(f)) { Sys.sleep(.3); return(f[1]) } }; NA }
rows <- function(f) if (is.na(f)) -1 else nrow(data.table::fread(f, header = TRUE))
info <- function(page) { wait(sprintf("document.querySelector('#page-%s .dataTables_info')?.innerText", page), 30); text(paste0("#page-", page, " .dataTables_info")) }
row_ready <- function(id) invisible(wait(sprintf("document.querySelector('#%s tbody tr td:nth-child(2)')", id), 30))

invisible(b$Page$navigate(URL)); check("home page loads", wait("window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()") && { js("window.__idle=0; $(document).on('shiny:idle',()=>{window.__idle++}); 0"); Sys.sleep(1); idle(); wait("document.querySelector('#home_chart .main-svg')") })
check("home totals", grepl("1,194", text("#home_stats")) && grepl("93,117", text("#home_stats")))

# Navigation
click(".nav-top a[data-go=r-overview]"); idle(); check("sidebar opens a workspace", text("#crumbs") |> grepl(pattern = "Researcher workspace"))
go("r-groups"); invisible(js("history.back()")); Sys.sleep(.6); check("browser back button", js("location.hash") == "#r-overview" && js("document.querySelector('.page.on').id") == "page-r-overview")
go("no-such-page"); check("unknown address shows a helpful page", grepl("Page not found", text(".page.on h1")))

# Filters on all four formats
for (k in c("quantile", "bins", "binary", "conditional")) {
  p <- paste0("r-", k); go(p); n0 <- info(p); pick(paste0("fmt_", k, "-group"), "sup"); n1 <- info(p); pick(paste0("fmt_", k, "-wave"), if (k == "bins") "1" else "2"); n2 <- info(p)
  check(paste(k, "filters narrow the table:", n0, "|", n1, "|", n2), length(unique(c(n0, n1, n2))) == 3)
  pick(paste0("fmt_", k, "-scale"), "ref"); check(paste(k, "score scale changes the chart"), grepl("general public", text(paste0("#fmt_", k, "-scale_note"))) && wait(sprintf("document.querySelector('#fmt_%s-scores .main-svg')", k)))
  f <- download(paste0("fmt_", k, "-csv")); check(paste(k, "export matches the filtered table"), rows(f) == as.numeric(gsub(",", "", sub(".* of ([0-9,]+).*", "\\1", n2))))
}

# Performance table opens the question
go("r-performance"); pick("rp_fmt", "binary"); row_ready("rp_table"); code <- text("#rp_table tbody tr:nth-child(3) td:nth-child(2)"); run("$('#rp_table tbody tr:nth-child(3) td:first-child').trigger('mousedown').trigger('click')"); invisible(wait("location.hash=='#r-binary'")); Sys.sleep(.8); idle()
check(paste("selecting a row opens that question:", code), js("location.hash") == "#r-binary" && js("document.getElementById('fmt_binary-item').value") == code)

# Waves, groups, cognitive, pilot
go("r-waves"); for (k in c("bins", "binary", "conditional", "quantile")) { pick("rw_fmt", k); Sys.sleep(.5); idle(); check(paste("compare waves:", k), js("document.querySelectorAll('#page-r-waves .shiny-output-error').length") == 0 && js("!!document.querySelector('#rw_chart .main-svg')")) }
go("r-groups"); for (k in c("bins", "binary", "conditional", "quantile")) { pick("rg_fmt", k); Sys.sleep(.5); idle(); check(paste("compare groups:", k), js("document.querySelectorAll('#page-r-groups .shiny-output-error').length") == 0 && grepl("of", text("#rg_stats"))) }
go("r-cognitive"); ms <- unlist(jsonlite::fromJSON(js("JSON.stringify(Object.keys(document.getElementById('rc_measure').selectize.options))"))); ok <- TRUE
for (s in c("main", "pilot")) { pick("rc_study", s); for (m in ms) { pick("rc_measure", m); ok <- ok && js("[...document.querySelectorAll('#page-r-cognitive .shiny-output-error')].every(e=>e.classList.contains('shiny-output-error-validation'))") } }
check(paste(length(ms), "cognitive measures show in both studies"), ok && length(ms) == 20); pick("rc_study", "main"); pick("rc_measure", "berlin_numeracy_score_sum"); check("missing scores say No data", grepl("No data", text("#rc_info")))
go("r-pilot"); for (v in c("Frame", "qorder", "Format")) { pick("pi_by", v); check(paste("pilot compared by", v), js("document.querySelectorAll('#page-r-pilot .shiny-output-error').length") == 0) }

# Explorer
go("r-explorer"); pick("ex_set", "data_forecasting/raw_data/Resolutions.csv"); check("explorer opens another dataset", grepl("real outcome", text("#ex_info")))
run("(()=>{const i=document.querySelector('#ex_table .dataTables_filter input'); i.value='percent'; $(i).trigger('keyup').trigger('input').trigger('search')})()"); invisible(wait("document.querySelector('#page-r-explorer .dataTables_info').innerText.includes('from')", 30)); idle(); n <- info("r-explorer"); f <- download("ex_csv")
check(paste("explorer search and filtered export:", n), grepl("from 36", n) && rows(f) == as.numeric(sub(".* of ([0-9]+) .*", "\\1", n)))
f <- download("ex_orig"); check("original file download is byte-identical", !is.na(f) && unname(tools::md5sum(f)) == unname(tools::md5sum("../data_forecasting/raw_data/Resolutions.csv")))

# Search
run("document.dispatchEvent(new KeyboardEvent('keydown',{key:'k',ctrlKey:true,bubbles:true}))"); run("(()=>{const q=document.getElementById('q'); q.value='g1948'; q.dispatchEvent(new Event('input'))})()")
check("search finds a question by code", grepl("US firearm background checks", text("#hits"))); run("document.querySelector('#hits button').click()"); invisible(wait("location.hash=='#r-quantile'")); Sys.sleep(.8); idle()
check("search opens that question", js("document.getElementById('fmt_quantile-item').value") == "G1948")

# Assistant workspace
go("a-sessions"); row_ready("as_table"); idle(); run("$('#as_table tbody tr:first-child td:first-child').trigger('mousedown').trigger('click')"); check("session detail opens", wait("document.querySelector('#as_cp table')")); f <- download("as_raw"); check("raw session file downloads", rows(f) > 0)
pick("as_study", "pilot"); check("pilot sessions load", js("document.querySelectorAll('#page-a-sessions .shiny-output-error').length") == 0 && grepl("of", info("a-sessions")))
go("a-datasets"); row_ready("ad_table"); idle(); run("$('#ad_table tbody tr:nth-child(2) td:first-child').trigger('mousedown').trigger('click')"); check("dataset fields open", wait("document.querySelector('#ad_fields table')")); nm <- text("#ad_detail h2"); Sys.sleep(.5); click("#ad_open"); invisible(wait("location.hash=='#r-explorer'")); Sys.sleep(2); idle(); check(paste("dataset opens in the explorer:", nm), grepl(nm, text("#ex_info"), fixed = TRUE))

# Participant preview
check("message recorder works (so the next check means something)", length(sent) > 50)
go("participant"); sent <- character(); nxt <- function() { click("#preview .btn-x.solid"); Sys.sleep(.1) }; h <- function() text("#preview h2")
set <- function(sel, v) run(sprintf("(()=>{const e=document.querySelector('%s'); e.value='%s'; e.dispatchEvent(new Event('input'))})()", sel, v))
nxt(); nxt(); nxt(); check("preview needs the consent box", grepl("Tick the box", text("#preview .pv-err"))); click("#preview input[type=checkbox]"); nxt(); nxt(); set("#preview input[type=range]", "70"); check("preview slider", grepl("70%", text("#preview .pv-big"))); nxt()
set("#pv-low", "9"); set("#pv-best", "5"); set("#pv-high", "12"); nxt(); check("preview rejects numbers out of order", grepl("between", text("#preview .pv-err"))); set("#pv-low", "2"); nxt()
for (i in 1:6) click("#pv-p1"); nxt(); check("preview needs all ten chips", grepl("all 10", text("#preview .pv-err"))); for (i in 1:4) click("#pv-p2"); check("preview stops at ten chips", js("document.getElementById('pv-p0').disabled")); nxt()
rv <- text("#preview"); check("preview review lists the answers", all(vapply(c("70%", "5 minutes", "60%", "40%"), grepl, NA, rv, fixed = TRUE))); click("#preview .pv-rev .btn-x"); nxt(); check("changing an answer returns to review", h() == "Check your answers"); nxt(); check("preview finishes", grepl("end of the preview", h()))
Sys.sleep(1); check(paste("preview sent nothing:", length(sent), "messages"), !length(setdiff(sent, "0")))
check("preview stored nothing in the browser", js("localStorage.length + sessionStorage.length") == 0)

# Original experiment, documents, layout
check("original experiment is served unchanged", identical(readLines(paste0(URL, "original-experiment/index.html"), warn = FALSE), readLines("../materials/index.html", warn = FALSE)))
go("docs"); check("documentation shows", nchar(text("#page-docs")) > 500)
for (w in c(1440, 820, 390)) { invisible(b$Emulation$setDeviceMetricsOverride(width = w, height = 900, deviceScaleFactor = 1, mobile = FALSE)); over <- character(); for (p in unlist(jsonlite::fromJSON(js("JSON.stringify([...document.querySelectorAll('.page')].map(p=>p.id.slice(5)))")))) { go(p); if (js("document.documentElement.scrollWidth>innerWidth")) over <- c(over, p) }; check(paste0("no sideways scrolling at ", w, " px ", paste(over, collapse = ",")), !length(over)) }
click("#menu"); Sys.sleep(.4); check("phone menu opens", js("document.querySelector('.side').getBoundingClientRect().left") >= 0)
check(paste("no script errors", paste(unique(bad), collapse = "; ")), !length(bad))
invisible(b$close()); unlink(DL, recursive = TRUE)
cat(sum(results), "of", length(results), "browser checks passed\n"); if (!all(results)) quit(status = 1)
