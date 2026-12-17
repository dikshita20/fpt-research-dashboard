# Chart builders. Each takes a finished summary and draws it.

fmt_num <- function(x) {
  out <- vapply(x, function(v) {
    if (is.na(v)) return("–")
    a <- abs(v)
    if (a >= 1000) formatC(v, format = "f", digits = 0, big.mark = ",")
    else if (a >= 100) formatC(v, format = "f", digits = 1) else if (a >= 1 || a == 0) formatC(v, format = "f", digits = 2)
    else if (a >= .01) formatC(v, format = "f", digits = 3) else formatC(signif(v, 2), format = "fg", digits = 2)
  }, "")
  sub("(\\.[0-9]*?)0+$", "\\1", sub("\\.0+$", "", out), perl = TRUE) |> sub(pattern = "\\.$", replacement = "")
}
fmt_int <- function(x) formatC(x, format = "d", big.mark = ",")

rgba <- function(hex, a) { v <- grDevices::col2rgb(hex); sprintf("rgba(%d,%d,%d,%s)", v[1], v[2], v[3], a) }

chart_layout <- function(p, x = "", y = "", legend = TRUE, left = 10, ...) {
  ax <- list(gridcolor = "#EAF0EC", zeroline = FALSE, linecolor = PALETTE$line, tickfont = list(size = 12, color = PALETTE$muted), automargin = TRUE, fixedrange = TRUE)
  p |> plotly::layout(
    font = list(family = "Segoe UI Variable Text, Segoe UI, system-ui, sans-serif", color = PALETTE$charcoal, size = 13),
    paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)",
    xaxis = utils::modifyList(ax, list(title = list(text = x, font = list(size = 12.5, color = PALETTE$muted), standoff = 12))),
    yaxis = utils::modifyList(ax, list(title = list(text = y, font = list(size = 12.5, color = PALETTE$muted), standoff = 12))),
    showlegend = legend, legend = list(orientation = "h", x = 0, y = 1.02, yanchor = "bottom", font = list(size = 12.5)),
    margin = list(l = left, r = 16, t = 34, b = 44), hovermode = "closest",
    hoverlabel = list(bgcolor = "#FFFFFF", bordercolor = PALETTE$mint, font = list(color = PALETTE$charcoal, size = 13), align = "left"), ...) |>
    plotly::config(displaylogo = FALSE, displayModeBar = FALSE, responsive = TRUE)
}

# Horizontal ranges: pale bar = p10 to p90, solid bar = p25 to p75, dot = median.
# s needs: cat (factor, top to bottom), .group, n, p10, p25, p50, p75, p90.
range_chart <- function(s, x_title, line = NULL, line_label = NULL, outer = "Middle 80% of scores", inner = "Middle 50%", mid = "Median", unit = "") {
  s$cat <- factor(s$cat, levels = unique(as.character(s$cat)))
  gs <- intersect(names(GROUP_COLOURS), unique(as.character(s$.group)))
  base <- length(levels(s$cat)) - as.integer(s$cat) + 1
  off <- if (length(gs) == 2) c(.17, -.17) else 0
  s$y <- base + off[match(as.character(s$.group), gs)]
  u <- if (nzchar(unit)) paste0(" ", unit) else ""
  s$tip <- sprintf("<b>%s%s</b> %s<br>%s, %s<br>%s: %s to %s<br>%s: %s to %s<br>%s responses<extra></extra>",
    fmt_num(s$p50), u, tolower(mid), s$.group, s$cat, inner, fmt_num(s$p25), fmt_num(s$p75), outer, fmt_num(s$p10), fmt_num(s$p90), fmt_int(s$n))
  p <- plotly::plot_ly()
  for (g in gs) {
    d <- s[as.character(s$.group) == g, ]; col <- GROUP_COLOURS[[g]]
    p <- p |>
      plotly::add_segments(data = d, x = ~p10, xend = ~p90, y = ~y, yend = ~y, line = list(color = rgba(col, .28), width = 5), legendgroup = g, showlegend = FALSE, hoverinfo = "skip") |>
      plotly::add_segments(data = d, x = ~p25, xend = ~p75, y = ~y, yend = ~y, line = list(color = col, width = 9), legendgroup = g, showlegend = FALSE, hoverinfo = "skip") |>
      plotly::add_markers(data = d, x = ~p50, y = ~y, name = g, legendgroup = g, hovertemplate = ~tip,
                          marker = list(size = 13, color = "#FFFFFF", line = list(color = col, width = 3)))
  }
  has_line <- !is.null(line) && !is.na(line); k <- length(levels(s$cat))
  # Extreme answers would squash the chart. Keep the axis on the bulk of the data
  # and say so when a pale bar runs past the edge.
  core <- range(c(s$p25, s$p75, if (has_line) line)); span <- diff(core); all <- range(c(s$p10, s$p90, core))
  xr <- if (span > 0) c(max(all[1], core[1] - span), min(all[2], core[2] + span)) else all
  if (xr[1] > all[1] || xr[2] < all[2]) x_title <- paste0(x_title, "<br>Some pale bars continue past the edge")
  pad <- if (diff(xr) > 0) diff(xr) * .04 else max(abs(xr[1]) * .1, .1)
  right <- has_line && line > mean(xr)
  extra <- list()
  if (!is.null(line) && !is.na(line)) extra <- list(
    shapes = list(list(type = "line", x0 = line, x1 = line, yref = "paper", y0 = 0, y1 = 1, line = list(color = PALETTE$charcoal, width = 1.6, dash = "dash"))),
    annotations = list(list(x = line, y = 1, yref = "paper", yanchor = "top", xanchor = if (right) "right" else "left", xshift = if (right) -5 else 5, showarrow = FALSE, text = line_label, font = list(size = 12, color = PALETTE$charcoal), bgcolor = "rgba(255,255,255,.85)")))
  p <- do.call(chart_layout, c(list(p, x = x_title, legend = length(gs) > 1), extra))
  p |> plotly::layout(xaxis = list(range = c(xr[1] - pad, xr[2] + pad)), yaxis = list(tickvals = rev(seq_len(k)), ticktext = levels(s$cat), range = c(.45, k + .55 + if (has_line) k * .1 else 0), showgrid = FALSE, tickfont = list(size = 12.5, color = PALETTE$charcoal)))
}

# Grouped bars. d needs: cat, .group, value, tip.
bar_chart <- function(d, horizontal = FALSE, x = "", y = "", suffix = "%") {
  gs <- intersect(names(GROUP_COLOURS), unique(as.character(d$.group)))
  lv <- unique(as.character(d$cat)); d$cat <- factor(d$cat, levels = if (horizontal) rev(lv) else lv)
  p <- plotly::plot_ly()
  for (g in if (horizontal) rev(gs) else gs) {
    e <- d[as.character(d$.group) == g, ]; e <- e[order(e$cat), ]
    args <- list(p, name = g, text = e$tip, textposition = "none", hovertemplate = "%{text}<extra></extra>",
                 marker = list(color = GROUP_COLOURS[[g]], line = list(color = "#FFFFFF", width = 1.5)))
    p <- do.call(plotly::add_bars, c(args, if (horizontal) list(x = e$value, y = e$cat, orientation = "h") else list(x = e$cat, y = e$value)))
  }
  p <- chart_layout(p, x, y, legend = length(gs) > 1, barmode = "group", bargap = .28)
  if (horizontal) p |> plotly::layout(legend = list(traceorder = "reversed"), yaxis = list(showgrid = FALSE, tickfont = list(color = PALETTE$charcoal)), xaxis = list(ticksuffix = suffix, rangemode = "tozero"))
  else p |> plotly::layout(xaxis = list(showgrid = FALSE, type = "category"), yaxis = list(ticksuffix = suffix, rangemode = "tozero"))
}

# Share of each group per score band, one panel per group so shapes stay readable.
distribution_chart <- function(x, group, x_title, bins = 24) {
  ok <- is.finite(x); x <- x[ok]; group <- droplevels(factor(group[ok]))
  br <- pretty(x, bins); mids <- utils::head(br, -1) + diff(br) / 2
  gs <- intersect(names(GROUP_COLOURS), levels(group))
  ps <- lapply(gs, function(g) {
    h <- graphics::hist(x[group == g], breaks = br, plot = FALSE); sh <- 100 * h$counts / sum(h$counts); m <- stats::median(x[group == g])
    plotly::plot_ly(x = mids, y = sh, type = "bar", name = g, width = NULL, textposition = "none",
      text = sprintf("<b>%.1f%%</b> of %s<br>%s to %s<br>%s people", sh, tolower(g), fmt_num(utils::head(br, -1)), fmt_num(br[-1]), fmt_int(h$counts)),
      hovertemplate = "%{text}<extra></extra>", marker = list(color = GROUP_COLOURS[[g]], line = list(color = "#FFFFFF", width = 1.5))) |>
      chart_layout(x_title, "", bargap = 0.04) |>
      plotly::layout(yaxis = list(ticksuffix = "%", nticks = 5))
  })
  if (length(ps) == 1) return(ps[[1]] |> plotly::layout(showlegend = FALSE))
  plotly::subplot(ps, nrows = length(ps), shareX = TRUE, margin = .05, titleX = TRUE) |>
    plotly::layout(showlegend = TRUE, legend = list(orientation = "h", x = 0, y = 1.02, yanchor = "bottom")) |>
    plotly::config(displayModeBar = FALSE, responsive = TRUE)
}

# Medians per question for both groups, joined by a line.
dumbbell_chart <- function(s, x_title) {
  s <- s[order(s$ref_reg - s$ref_sup), ]; s$y <- seq_len(nrow(s))
  tip <- function(v, g, n) sprintf("<b>%s</b> median<br>%s<br>%s<br>%s forecasts", fmt_num(v), g, s$label, fmt_int(n))
  plotly::plot_ly(data = s) |>
    plotly::add_segments(x = ~ref_reg, xend = ~ref_sup, y = ~y, yend = ~y, line = list(color = "#D3DDD7", width = 3), showlegend = FALSE, hoverinfo = "skip") |>
    plotly::add_markers(x = ~ref_reg, y = ~y, name = GROUPS[["reg"]], text = tip(s$ref_reg, GROUPS[["reg"]], s$n_reg), hovertemplate = "%{text}<extra></extra>", marker = list(size = 12, color = PALETTE$reg, line = list(color = "#FFF", width = 2))) |>
    plotly::add_markers(x = ~ref_sup, y = ~y, name = GROUPS[["sup"]], text = tip(s$ref_sup, GROUPS[["sup"]], s$n_sup), hovertemplate = "%{text}<extra></extra>", marker = list(size = 12, color = PALETTE$sup, line = list(color = "#FFF", width = 2))) |>
    chart_layout(x_title) |>
    plotly::layout(yaxis = list(tickvals = s$y, ticktext = s$label, showgrid = FALSE, tickfont = list(color = PALETTE$charcoal, size = 12.5), range = c(.3, nrow(s) + .7)),
                   legend = list(y = 1.005))
}

# Median per wave with the middle 50% shaded.
wave_chart <- function(s, y_title) {
  gs <- intersect(names(GROUP_COLOURS), unique(as.character(s$.group))); p <- plotly::plot_ly()
  for (g in gs) {
    d <- s[as.character(s$.group) == g, ]; d <- d[order(d$wave), ]; col <- GROUP_COLOURS[[g]]; off <- if (length(gs) == 2) c(-.06, .06)[match(g, gs)] else 0
    d$x <- d$wave + off
    p <- p |>
      plotly::add_segments(data = d, x = ~x, xend = ~x, y = ~p25, yend = ~p75, line = list(color = rgba(col, .35), width = 8), showlegend = FALSE, legendgroup = g, hoverinfo = "skip") |>
      plotly::add_trace(data = d, x = ~x, y = ~p50, type = "scatter", mode = "lines+markers", name = g, legendgroup = g, line = list(color = col, width = 2), marker = list(size = 10, color = col, line = list(color = "#FFF", width = 2)),
        text = sprintf("<b>%s</b> median<br>%s, wave %s<br>Middle 50%%: %s to %s<br>%s forecasts", fmt_num(d$p50), g, d$wave, fmt_num(d$p25), fmt_num(d$p75), fmt_int(d$n)), hovertemplate = "%{text}<extra></extra>")
  }
  w <- sort(unique(s$wave))
  chart_layout(p, "", y_title, legend = length(gs) > 1) |>
    plotly::layout(xaxis = list(tickvals = w, ticktext = paste("Wave", w), showgrid = FALSE, range = c(min(w) - .5, max(w) + .5)), yaxis = list(rangemode = "tozero"))
}
