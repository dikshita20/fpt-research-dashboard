# Descriptive summaries of scores that the original pipeline already computed.
# Nothing here re-scores a forecast.

pctl <- function(x, p) unname(stats::quantile(x, p, na.rm = TRUE))

# Percentiles per cell. Used instead of means because S-scores and conditional
# errors contain extreme values that would swamp an average.
summarise_range <- function(d, value, by) {
  d <- d[!is.na(d[[value]]), , drop = FALSE]
  if (!nrow(d)) return(NULL)
  d |> dplyr::group_by(dplyr::across(dplyr::all_of(by))) |>
    dplyr::summarise(n = dplyr::n(), p10 = pctl(.data[[value]], .1), p25 = pctl(.data[[value]], .25),
                     p50 = pctl(.data[[value]], .5), p75 = pctl(.data[[value]], .75), p90 = pctl(.data[[value]], .9),
                     .groups = "drop") |> as.data.frame()
}

question_summary <- function(fmt, wave = "all") {
  d <- load_scores(fmt); if (wave != "all") d <- d[d$wave == as.numeric(wave), ]
  s <- d |> dplyr::group_by(item) |> dplyr::summarise(
    forecasts = dplyr::n(),
    raw_reg = stats::median(.raw[group == "reg"]), raw_sup = stats::median(.raw[group == "sup"]),
    ref_reg = stats::median(.ref[group == "reg"]), ref_sup = stats::median(.ref[group == "sup"]),
    n_reg = sum(group == "reg"), n_sup = sum(group == "sup"), .groups = "drop") |> as.data.frame()
  s$label <- question_label(s$item, fmt == "binary")
  s$unit <- load_questions()$unit[match(s$item, load_questions()$item)]
  s
}

wave_table <- function(fmt, group = "reg") {
  d <- load_scores(fmt); d <- d[d$group == group, ]
  s <- d |> dplyr::group_by(item, wave) |> dplyr::summarise(m = stats::median(.raw), .groups = "drop") |>
    dplyr::arrange(wave) |> tidyr::pivot_wider(names_from = wave, values_from = m, names_prefix = "Wave ") |> as.data.frame()
  cbind(Question = question_label(s$item, fmt == "binary"), Code = s$item, s[-1])
}

# Typical forecast distribution: the median participant's answer at each quantile.
typical_quantiles <- function(d) {
  d |> dplyr::group_by(.group, wave) |>
    dplyr::summarise(n = dplyr::n(), p10 = stats::median(`1`), p25 = stats::median(`2`), p50 = stats::median(`3`),
                     p75 = stats::median(`4`), p90 = stats::median(`5`), .groups = "drop") |> as.data.frame()
}

# ---- Data-quality checks (counts only, nothing is removed or altered) -------
quality_checks <- function() once("quality", {
  q <- load_scores("quantile"); b <- load_scores("bins"); cdt <- load_scores("conditional")
  s <- load_sessions("main"); m <- load_cognitive("main")
  mono <- with(q, `1` <= `2` & `2` <= `3` & `3` <= `4` & `4` <= `5`)
  sums <- rowSums(b[, as.character(1:5)])
  fin <- s[s$.final & !is.na(s$wave), ]
  full <- tapply(seq_len(nrow(fin)), fin$subject_id, function(i) length(unique(fin$wave[i][fin$completed[i]])) >= 2)
  dup <- function(d) sum(duplicated(d[, c("subject_id", "wave", "item")]))
  miss <- sum(vapply(MEASURES$id, function(k) sum(is.na(m[[k]])), 0))
  row <- function(check, count, total, note) data.frame(Check = check, Count = count, Total = total, Note = note)
  rbind(
    row("Quantile forecasts out of order", sum(!mono), nrow(q), "A higher percentage was given a lower value. The pipeline scores these as entered."),
    row("Probability forecasts not adding to 100%", sum(abs(sums - 1) > 1e-6), nrow(b), "The survey form required a total of 100%."),
    row("Quantile scores at the cap of 5", sum(q$.own >= 5), nrow(q), "Standardized S-scores above 5 are set to 5 by the pipeline."),
    row("Conditional scores at the cap of 5", sum(cdt$.own >= 5), nrow(cdt), "Standardized errors above 5 are set to 5 by the pipeline."),
    row("Repeated forecasts", sum(vapply(names(FORMATS), function(f) dup(load_scores(f)), 0)), sum(vapply(names(FORMATS), function(f) nrow(load_scores(f)), 0)), "Same participant, wave and question within one format."),
    row("Final participants without two completed task sessions", sum(!full), length(full), "Cognitive tasks were in waves 3 and 5. These participants are kept, with missing values."),
    row("Missing cognitive scores", miss, nrow(m) * nrow(MEASURES), "Participant-level scores across all 20 measures.")
  )
})

missing_by_measure <- function(study = "main") {
  m <- load_cognitive(study)
  data.frame(Measure = MEASURES$name, Available = vapply(MEASURES$id, function(k) sum(!is.na(m[[k]])), 0L),
             Missing = vapply(MEASURES$id, function(k) sum(is.na(m[[k]])), 0L), row.names = NULL)
}
