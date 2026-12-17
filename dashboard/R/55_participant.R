# Participant preview. The whole walk-through runs in the browser (www/preview.js).
# It registers no Shiny inputs, so no answer ever reaches R, a file or a server.
participant_ui <- function() page("participant", "Participant preview", "A design preview of how taking part could feel. It uses practice questions, not study questions.",
  callout(tags$strong("Preview only. "), "Your answers stay in this browser tab and disappear when you leave. Nothing is saved, sent or added to the research data.", kind = "keep"),
  tags$div(class = "row-x pv-tools", tags$button(type = "button", class = "btn-x", id = "pv-phone", `aria-pressed` = "false", "Show at phone size")),
  tags$div(id = "pv-frame", tags$div(id = "preview", role = "region", `aria-label` = "Survey preview")),
  card("The full experiment", tags$p("The cognitive tasks used in the study, as working demos. The redesigned version has the same tasks, wording, timing and scoring with a clearer look. Each opens in a new tab."),
    tags$ul(tags$li("Use a window at least 840 pixels wide. Smaller windows get a message asking you to enlarge them."),
      tags$li("The original demo loads chart code from the internet, so it needs a connection. The redesigned one does not."),
      tags$li("To get results, pick one task. The full study shows none, as in the original."),
      tags$li("Nothing is sent to the researchers.")),
    if (dir.exists("experiment-demo")) tagList(tags$a(class = "btn-x solid", href = "redesigned-experiment/tasks.html", target = "_blank", rel = "noopener", "Try one task and see results"), " ",
      tags$a(class = "btn-x", href = "redesigned-experiment/index.html", target = "_blank", rel = "noopener", "Open the full redesigned study")), " ",
    tags$a(class = "btn-x", href = "original-experiment/index.html", target = "_blank", rel = "noopener", "Open the original demo")))
