# Checks the dashboard against the original files. Reads only; writes nothing to the repository.
# Run from the dashboard folder:  Rscript tests/run_tests.R
suppressPackageStartupMessages({ library(shiny); library(dplyr); library(testthat) })
for (f in sort(list.files("R", full.names = TRUE))) source(f, encoding = "UTF-8")

orig <- function(rel) utils::read.csv(file.path(FPT_ROOT, rel), check.names = FALSE, na.strings = c("NA", ""), fileEncoding = "UTF-8")   # a different reader from the app's
same <- function(a, b, tol = 1e-9) { if (is.numeric(a) && is.numeric(b)) identical(is.na(a), is.na(b)) && all(abs(a - b) <= tol * pmax(1, abs(b)), na.rm = TRUE) else identical(as.character(a), as.character(b)) }
from_rmd <- function(start) eval(parse(text = rmd_function("data_forecasting/FPT Forecasting.Rmd", start)), envir = globalenv())

test_that("the app holds every original score value unchanged", {
  for (k in names(FORMATS)) {
    o <- orig(FORMATS[[k]]$file); a <- load_scores(k)
    expect_equal(nrow(a), nrow(o)); expect_equal(names(a)[!startsWith(names(a), ".")], names(o))
    for (v in names(o)) expect_true(same(a[[v]], o[[v]]), info = paste(k, v))
  }
})

test_that("saved scores equal the original scoring functions applied again", {
  sscore <- from_rmd("sscore <- function"); ord_bs <- from_rmd("ord_bs <- function")
  q <- load_scores("quantile")
  expect_true(same(sscore(c(.05, .25, .5, .75, .95), as.matrix(q[, as.character(1:5)]), q$resolution_31May2024)$total_score, q$total_score))
  b <- load_scores("bins"); r <- load_resolutions()
  expect_true(same(ord_bs(as.matrix(b[, as.character(1:5)]), r$bin_number[match(b$item, r$item)], rep(5, nrow(b))), b$obscore))
  y <- load_scores("binary"); expect_true(same(2 * (y$forecast / 100 - y$.outcome)^2, y$bscore))
  d <- load_scores("conditional"); expect_true(same(abs(d$forecast - d$resolution_31May2024), d$diff))
})

test_that("the shared scale is the original column for superforecasters", {
  for (k in names(FORMATS)) {
    f <- FORMATS[[k]]; o <- orig(f$file); a <- load_scores(k); s <- o$group == "sup"
    expect_true(same(a$.ref[s], o[[f$ref]][s])); expect_true(all(is.na(o[[f$ref]][!s]))); expect_true(same(a$.ref[!s], o[[f$own]][!s]))
  }
})

test_that("question medians match a separate calculation for every format and wave", {
  for (k in names(FORMATS)) {
    f <- FORMATS[[k]]; o <- orig(f$file)
    for (w in c("all", sort(unique(o$wave)))) {
      e <- if (w == "all") o else o[o$wave == as.numeric(w), ]; s <- question_summary(k, w)
      for (g in names(GROUPS)) {
        m <- tapply(e[[f$raw]][e$group == g], e$item[e$group == g], stats::median)
        expect_true(same(s[[paste0("raw_", g)]], unname(as.numeric(m[s$item]))), info = paste(k, w, g))
      }
    }
  }
})

test_that("percentile ranges and wave tables match a separate calculation", {
  o <- orig(FORMATS$quantile$file); e <- o[o$item == "G1948" & o$group == "reg" & o$wave == 4, ]
  d <- load_scores("quantile"); s <- summarise_range(d[d$item == "G1948", ], ".raw", c(".group", "wave")); s <- s[s$wave == 4 & s$.group == "General public", ]
  expect_equal(unlist(s[c("p10", "p25", "p50", "p75", "p90")], use.names = FALSE), unname(stats::quantile(e$total_score, c(.1, .25, .5, .75, .9))))
  expect_equal(wave_table("quantile")[["Wave 4"]][wave_table("quantile")$Code == "G1948"], stats::median(e$total_score))
})

test_that("cognitive measures equal the original summary file", {
  for (s in c("main", "pilot")) { o <- orig(file.path(cog_dir(s), "convenience_datasets/summary_scores_all_tasks_by_subject_id.csv")); a <- load_cognitive(s); for (m in MEASURES$id) expect_true(same(a[[m]], o[[m]]), info = m) }
})

test_that("filters and exports give exactly the matching original rows", {
  for (k in names(FORMATS)) {
    o <- orig(FORMATS[[k]]$file); it <- o$item[o$group == "sup"][1]; w <- o$wave[o$item == it & o$group == "sup"][1]
    srv <- function(input, output, session) format_server(k, reactiveVal(NULL))
    testServer(srv, {
      set <- function(...) { l <- list(...); names(l) <- paste0("fmt_", k, "-", names(l)); do.call(session$setInputs, l) }
      for (g in c("both", "reg", "sup")) for (wv in c("all", w)) {
        set(item = it, wave = as.character(wv), group = g, scale = "raw")
        e <- o[o$item == it & (wv == "all" | o$wave == wv) & (g == "both" | o$group == g), ]
        x <- utils::read.csv(output[[paste0("fmt_", k, "-csv")]], check.names = FALSE, na.strings = c("NA", ""))
        expect_equal(nrow(x), nrow(e), info = paste(k, g, wv)); for (v in names(e)) expect_true(same(x[[v]], e[[v]]), info = paste(k, v))
      }
    })
  }
})

test_that("a filter with no matches explains itself instead of failing", {
  srv <- function(input, output, session) format_server("conditional", reactiveVal(NULL))
  testServer(srv, { session$setInputs(`fmt_conditional-item` = "G2006", `fmt_conditional-wave` = "7", `fmt_conditional-group` = "both", `fmt_conditional-scale` = "raw")
    expect_error(output[["fmt_conditional-answers"]], "No forecasts match") })
})

test_that("every catalogued dataset opens, has fields, and others are refused", {
  ct <- load_catalog(); expect_equal(nrow(ct), 70)
  for (p in ct$path) { d <- load_dataset(p); expect_gt(ncol(d), 0); expect_equal(nrow(load_fields(p)), ncol(d), info = p) }
  expect_error(load_dataset("../secrets.csv")); expect_null(raw_session_file("main", "../../README"))
})

test_that("a missing file gives a clear message", expect_error(read_table("nope.csv"), "missing from the repository"))

test_that("every question has wording and a label, and every chart builds", {
  q <- load_questions(); expect_equal(nrow(q), 36); expect_false(anyNA(q$wording)); expect_true(all(q$label != q$item))
  for (k in names(FORMATS)) for (i in unique(load_scores(k)$item)) { d <- load_scores(k); d <- d[d$item == i, ]; expect_s3_class(answers_chart(k, d, q[q$item == i, ]), "plotly") }
})

test_that("the app has no code that writes to the repository or sends preview answers", {
  src <- unlist(lapply(list.files("R", full.names = TRUE), readLines, warn = FALSE))
  expect_false(any(grepl("write\\.csv|saveRDS|writeLines|file\\.remove|file\\.rename|download\\.file|dbConnect|httr|curl", src)))
  js <- paste(readLines("www/preview.js", warn = FALSE), collapse = "\n"); js <- sub("^(//[^\n]*\n)+", "", js)
  expect_false(grepl("fetch\\(|XMLHttp|sendBeacon|localStorage|sessionStorage|indexedDB|cookie|Shiny|WebSocket", js))
  expect_true(any(grepl('host = "127.0.0.1"', readLines("run.R"), fixed = TRUE)))
})
