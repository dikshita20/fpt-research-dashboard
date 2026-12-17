# Data access layer. READ ONLY: this is the only file that touches the research
# data, and it never writes. A future live-data module can replace these
# functions (see docs/ARCHITECTURE.md) without changing any page.

.store <- new.env(parent = emptyenv())

once <- function(key, expr) {
  if (!exists(key, envir = .store, inherits = FALSE)) assign(key, force(expr), envir = .store)
  get(key, envir = .store)
}

repo_path <- function(...) file.path(FPT_ROOT, ...)

read_table <- function(rel, ...) {
  p <- repo_path(rel)
  if (!file.exists(p)) stop("This file is missing from the repository: ", rel, call. = FALSE)
  d <- as.data.frame(data.table::fread(p, showProgress = FALSE, na.strings = c("NA", ""), encoding = "UTF-8", ...), check.names = FALSE)
  # fread keeps CSV-escaped quotes doubled; undo that so text matches the file
  for (k in which(vapply(d, is.character, NA))) if (any(grepl("\"\"", d[[k]], fixed = TRUE))) d[[k]] <- gsub("\"\"", "\"", d[[k]], fixed = TRUE)
  d
}

group_label <- function(g) unname(GROUPS[as.character(g)])

# ---- Forecast scores -------------------------------------------------------
# Adds display columns only; original columns and values are kept as they are.
load_scores <- function(fmt) once(paste0("scores_", fmt), {
  f <- FORMATS[[fmt]]
  d <- read_table(f$file)
  d$.group <- factor(group_label(d$group), levels = unname(GROUPS))
  d$.raw <- as.numeric(d[[f$raw]])
  d$.own <- as.numeric(d[[f$own]])
  # The original column is NA for the general public, whose own standardization
  # already is the public reference. Filling it in puts both groups on one scale.
  d$.ref <- ifelse(d$group == "sup", as.numeric(d[[f$ref]]), d$.own)
  if (fmt == "binary") d <- cbind(d, .outcome = binary_outcome(d$item, d$wave))
  d
})

load_resolutions <- function() once("resolutions", read_table("data_forecasting/raw_data/Resolutions.csv"))

# Same rule as the original pipeline: wave 7 uses binary_resolution2.
binary_outcome <- function(item, wave) {
  r <- load_resolutions(); i <- match(item, r$item)
  ifelse(wave == 7, as.logical(r$binary_resolution2[i]), as.logical(r$binary_resolution1[i]))
}

# ---- Question wording ------------------------------------------------------
# Wording lives in the second header row of the raw Qualtrics exports.
clean_wording <- function(x) {
  x <- gsub("\\s+", " ", x)
  x <- sub("^(This is item .*? score: |Item \\[Field-itct\\] of (\\[Field-itall\\]|[0-9]+) (\\(part [0-9]\\) )?)", "", x, perl = TRUE)
  x <- gsub("[Field-date_start]", "[start date]", x, fixed = TRUE)
  x <- gsub("[Field-date_end]", "[end date]", x, fixed = TRUE)
  trimws(x)
}
first_question <- function(x) sub("^(.*?\\?).*$", "\\1", x, perl = TRUE)

load_questions <- function() once("questions", {
  heads <- lapply(c("Study 2 Wave 246 Final.csv", "Study 2 Wave 17 Final.csv"), function(f)
    unlist(read_table(file.path("data_forecasting/raw_data", f), nrows = 1, header = TRUE, colClasses = "character")))
  pick <- function(col) { for (h in heads) if (!is.null(h) && col %in% names(h)) return(clean_wording(h[[col]])); NA_character_ }
  r <- load_resolutions()
  lab <- utils::read.csv("config/question_labels.csv", stringsAsFactors = FALSE)
  blab <- utils::read.csv("config/binary_labels.csv", stringsAsFactors = FALSE)
  q <- data.frame(item = r$item, form = r$form, unit = r$unit, resolution = r$resolution_31May2024, bin = r$bin_number)
  q$label <- lab$label[match(q$item, lab$item)]
  q$binary_label <- blab$label[match(q$item, blab$item)]
  q$wording <- vapply(q$item, function(i) first_question(pick(paste0(i, "_1"))), "")
  w17 <- heads[[2]]
  q$binary_wording <- vapply(q$item, function(i) {
    if (is.na(q$binary_label[q$item == i])) return(NA_character_)
    first_question(if (paste0(i, "_c_1") %in% names(w17)) clean_wording(w17[[paste0(i, "_c_1")]]) else pick(paste0(i, "_p_1")))
  }, "")
  q$label <- ifelse(is.na(q$label), q$item, q$label)
  q
})

question_label <- function(item, binary = FALSE) {
  q <- load_questions(); i <- match(item, q$item)
  out <- if (binary) q$binary_label[i] else q$label[i]
  ifelse(is.na(out), item, out)
}

question_choices <- function(fmt) {
  items <- unique(load_scores(fmt)$item)
  lab <- question_label(items, fmt == "binary")
  o <- order(lab)
  stats::setNames(items[o], paste0(lab[o], " (", items[o], ")"))
}

default_question <- function(fmt) { i <- unique(load_scores(fmt)$item); c(intersect(c("G2006", "G1588"), i), i)[1] }

# Preset answer ranges, in the order the original pipeline assigns them.
load_bin_labels <- function(item) {
  h <- once("w17_head", unlist(read_table("data_forecasting/raw_data/Study 2 Wave 17 Final.csv", nrows = 1, colClasses = "character")))
  cols <- grep(paste0("^", item, "_p_[0-9]+$"), names(h), value = TRUE)
  cols <- cols[order(substring(cols, nchar(cols)))]
  if (length(cols) != 5) return(paste("Range", 1:5))
  x <- sub("^.* - (?=(Less|Greater|At least|More|Below|Above|Between))", "", gsub("\\s+", " ", h[cols]), perl = TRUE)
  x <- sub("Greater than or equal to (.*) and less than (.*)", "\\1 to under \\2", x)
  x <- sub("Greater than or equal to (.*)", "\\1 or more", x)
  unname(sub("Less than (.*)", "Under \\1", x))
}

# ---- Pilot -----------------------------------------------------------------
load_pilot_scores <- function() once("pilot_scores", read_table("data_pilot_forecasting/processed_data/pilot scores.csv"))
load_pilot_consistency <- function() once("pilot_tau", read_table("data_pilot_forecasting/processed_data/consistency scores.csv"))

# ---- Cognitive tasks -------------------------------------------------------
cog_dir <- function(study) if (study == "pilot") "data_pilot_cognitive_tasks" else "data_cognitive_tasks"

load_groups <- function() once("groups", read_table("data_cognitive_tasks/metadata_tables/subject_id_group.csv"))

load_cognitive <- function(study = "main") once(paste0("cog_", study), {
  d <- read_table(file.path(cog_dir(study), "convenience_datasets/summary_scores_all_tasks_by_subject_id.csv"))
  d$.group <- if (study == "main") {
    g <- load_groups(); factor(group_label(g$group[match(d$subject_id, g$subject_id)]), levels = unname(GROUPS))
  } else factor("All participants")
  d
})

load_sessions <- function(study = "main") once(paste0("sessions_", study), {
  d <- read_table(file.path(cog_dir(study), "metadata_tables/session.csv"))
  d$completed <- as.logical(d$completed)
  d$added_at <- as.POSIXct(d$added_at, tz = "UTC"); d$last_accessed <- as.POSIXct(d$last_accessed, tz = "UTC")
  if (study == "main") {
    g <- load_groups(); d$.group <- group_label(g$group[match(d$subject_id, g$subject_id)])
    fc <- read_table("data_cognitive_tasks/metadata_tables/final_completers.csv")$subject_id
  } else {
    d$.group <- NA_character_
    fc <- read_table("data_pilot_cognitive_tasks/metadata_tables/final_completers.csv")$subject_id
  }
  d$.final <- d$subject_id %in% fc
  d
})
load_checkpoints <- function(study = "main") once(paste0("checkpoints_", study),
  read_table(file.path(cog_dir(study), "metadata_tables/data_checkpoints.csv"), select = c("session_id", "data_checkpoint", "data_checkpoint_ind", "added_at")))
load_restarts <- function(study = "main") once(paste0("restarts_", study),
  read_table(file.path(cog_dir(study), "metadata_tables/session_restarts.csv")))
load_versions <- function(study = "main") once(paste0("versions_", study),
  read_table(file.path(cog_dir(study), "metadata_tables/task_aig_version.csv")))

# ---- Dataset catalog -------------------------------------------------------
describe_dataset <- function(path) {
  b <- basename(path)
  known <- c(
    "scores_quantile.csv" = "S-scores for every quantile forecast",
    "scores_probability with pre-set bins.csv" = "Ordinal Brier scores for preset-range forecasts",
    "scores_binary probability.csv" = "Brier scores for yes/no forecasts",
    "scores_conditional.csv" = "Errors for conditional forecasts",
    "Resolutions.csv" = "The real outcome of each question",
    "pilot scores.csv" = "S-scores for pilot quantile forecasts",
    "consistency scores.csv" = "Agreement between pilot quantile and probability answers",
    "summary_scores_all_tasks_by_session.csv" = "One row per session, one column per task score",
    "summary_scores_all_tasks_by_subject_id.csv" = "One row per participant, one column per task score",
    "session.csv" = "Every session: participant, form, wave and completion",
    "session_restarts.csv" = "Each time a session was reopened",
    "data_checkpoints.csv" = "When each session reached each save point",
    "subject_id_group.csv" = "General public or superforecaster, per participant",
    "final_completers.csv" = "Participants who finished the study",
    "task_aig_version.csv" = "Which task version each session received",
    "incentive_condition.csv" = "Pilot payment schedule per participant",
    "recruitment_condition.csv" = "Whether pilot participants were invited to wave 0",
    "raven_correct_answers.csv" = "Answer key for the Raven matrices",
    "shipley_scores.csv" = "Scored Shipley items (raw items are withheld)")
  if (b %in% names(known)) return(unname(known[b]))
  if (grepl("Wave", b)) return("Anonymized Qualtrics export")
  n <- gsub("_", " ", sub("^data_", "", sub("\\.csv$", "", b)))
  if (grepl("_scores", b)) paste("Scored answers:", sub(" scores$", "", n)) else paste("Trial data:", sub(" raw$", "", n))
}

load_catalog <- function() once("catalog", {
  dirs <- c("Forecasting" = "data_forecasting", "Cognitive tasks" = "data_cognitive_tasks",
            "Pilot forecasting" = "data_pilot_forecasting", "Pilot cognitive tasks" = "data_pilot_cognitive_tasks")
  out <- do.call(rbind, lapply(names(dirs), function(n) {
    d <- dirs[[n]]
    # list folder by folder so the thousands of raw session files are not scanned
    subs <- setdiff(list.dirs(repo_path(d), recursive = FALSE, full.names = FALSE), c("raw_session_data", "cache", "codebooks"))
    f <- unlist(lapply(c("", subs), function(s) {
      x <- list.files(if (nzchar(s)) repo_path(d, s) else repo_path(d), pattern = "\\.csv$")
      if (length(x)) file.path(d, if (nzchar(s)) file.path(s, x) else x)
    }))
    data.frame(study = n, path = f)
  }))
  out$name <- basename(out$path)
  out$kind <- ifelse(grepl("raw_data/", out$path), "Raw", ifelse(grepl("metadata", out$path), "Study records",
              ifelse(grepl("convenience", out$path), "Summary", ifelse(grepl("processed_data", out$path), "Scores", "Task data"))))
  out$about <- vapply(out$path, describe_dataset, "")
  info <- file.info(repo_path(out$path))
  out$size_mb <- info$size / 1e6
  out
})

load_dataset <- function(path) {
  stopifnot(path %in% load_catalog()$path)   # only catalogued files can be opened
  read_table(path)
}

count_raw_sessions <- function(study = "main") once(paste0("nraw_", study),
  length(list.files(repo_path(cog_dir(study), "raw_session_data"), pattern = "\\.csv$")))

raw_session_file <- function(study, session_id) {
  if (!grepl("^[A-Za-z0-9]+$", session_id)) return(NULL)
  p <- repo_path(cog_dir(study), "raw_session_data", paste0(session_id, ".csv"))
  if (file.exists(p)) p
}

# ---- Field definitions -----------------------------------------------------
parse_md_codebook <- function() once("md_codebook", {
  x <- readLines(repo_path("data_forecasting/codebook.md"), encoding = "UTF-8", warn = FALSE)
  sec <- NA; rows <- list()
  for (l in x) {
    if (grepl("^# ", l)) sec <- l
    if (grepl("^\\+ ", l)) {
      parts <- strsplit(sub("^\\+ ", "", l), " - ", fixed = TRUE)[[1]]
      vars <- regmatches(parts[1], gregexpr("(?<=`)[^`]+(?=`)", parts[1], perl = TRUE))[[1]]
      rows[[length(rows) + 1]] <- data.frame(section = sec, variable = vars, description = gsub("`", "", paste(parts[-1], collapse = " - ")))
    }
  }
  do.call(rbind, rows)
})

read_docx_codebook <- function(path) {
  tmp <- tempfile(); on.exit(unlink(tmp, recursive = TRUE))
  utils::unzip(path, files = "word/document.xml", exdir = tmp)
  rows <- xml2::xml_find_all(xml2::read_xml(file.path(tmp, "word/document.xml")), ".//w:tbl//w:tr")
  cells <- lapply(rows, function(r) vapply(xml2::xml_find_all(r, "./w:tc"), xml2::xml_text, ""))
  cells <- Filter(function(z) length(z) == 2, cells)[-1]
  data.frame(variable = vapply(cells, `[`, "", 1), description = vapply(cells, `[`, "", 2))
}

# Fields of a dataset with definitions from the repository's own codebooks.
load_fields <- function(path) once(paste0("fields_", path), {
  cols <- names(read_table(path, nrows = 5))
  desc <- rep(NA_character_, length(cols))
  if (grepl("^data_forecasting/processed_data", path)) {
    cb <- parse_md_codebook()
    cb <- cb[cb$section == "# Shared Variables" | grepl(basename(path), cb$section, fixed = TRUE), ]
    desc <- cb$description[match(cols, cb$variable)]
  } else if (grepl("cognitive", path)) {
    doc <- repo_path("data_cognitive_tasks/codebooks", sub("\\.csv$", ".docx", basename(path)))
    if (file.exists(doc)) { cb <- read_docx_codebook(doc); desc <- cb$description[match(cols, cb$variable)] }
  }
  data.frame(Field = cols, Definition = ifelse(is.na(desc), "Not defined in the repository's codebooks", desc))
})
