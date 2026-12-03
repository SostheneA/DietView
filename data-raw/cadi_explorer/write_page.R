# ==============================================================================
# write_page.R : writes the page of the CADI explorer (index.html), from R (htmltools)
# ------------------------------------------------------------------------------
# The page is only a skeleton: header, tabs, sidebar controls and empty panels.
# app.js and learn.js fill it in the browser from the JSON in data/. Element
# ids and classes are what app.js looks for, so keep them when you edit.
# Labels are English; app.js replaces every element with a data-i attribute by
# its EN/FR text from the STR dictionary in app.js.
#
# Called by build.R:  write_page(file.path(site_dir, "index.html"))
# ==============================================================================
write_page <- function(file, title = "Taxonomic Prey Trees Explorer: southern Gulf of St. Lawrence",
                       description = paste("Diet of the fish predators of the southern Gulf of",
                         "St. Lawrence (DFO September survey): taxonomic prey trees, digestion bias",
                         "and predator-prey food web, computed with the DietView R package.")) {
  library(htmltools)
  i18n <- function(tag, key) tagAppendAttributes(tag, `data-i` = key)
  # a labelled <select>; `only` = the view that shows it (diet, digestion, foodweb)
  ctl_select <- function(id, key, label, only = NULL, hidden = FALSE, box_id = NULL, ...)
    div(class = paste(c("control", if (!is.null(only)) paste0(only, "-only")), collapse = " "),
        id = box_id, hidden = if (hidden) NA,
        i18n(tags$label(`for` = id, label), key), tags$select(id = id, ...))
  # a group of radio buttons; opts = list(c(value, key, label[, label_id]))
  ctl_radios <- function(name, key, label, opts, checked, only, hidden = FALSE)
    div(class = paste0("control ", only, "-only"), hidden = if (hidden) NA,
        i18n(span(class = "control-label", label), key),
        div(class = "radios", lapply(opts, function(o)
          tags$label(id = if (length(o) > 3) o[4], hidden = if (length(o) > 3) NA,
            tags$input(type = "radio", name = name, value = o[1],
                       checked = if (o[1] == checked) NA),
            " ", i18n(span(o[3]), o[2])))))
  tab <- function(view, key, label, extra = NULL, id = NULL)
    i18n(tags$button(class = paste(c("tab", extra), collapse = " "), id = id,
                     `data-view` = view, label), key)
  hint <- function(only, key, text, hidden = TRUE)
    i18n(p(class = paste0("hint ", only, "-only"), hidden = if (hidden) NA, text), key)
  favicon <- paste0("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' ",
    "viewBox='0 0 32 32'%3E%3Ccircle cx='16' cy='16' r='15' fill='%231f77b4'/%3E",
    "%3Ccircle cx='16' cy='16' r='6' fill='%23fff'/%3E%3C/svg%3E")

  # htmltools moves <head> content out of as.character(), so the head is written as text
  head <- list(
      tags$meta(charset = "utf-8"),
      tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
      tags$title(title),
      tags$meta(name = "description", content = description),
      tags$link(rel = "icon", href = favicon),
      tags$link(rel = "stylesheet", href = "app.css"),
      tags$script(src = "libs/plotly.min.js"),
      tags$script(type = "module", src = "app.js"))
  body <- tags$body(
      tags$header(class = "topbar",
        div(class = "brand", span(class = "logo", HTML("&#9685;")), h1(id = "appTitle", "DietView")),
        div(class = "top-actions", div(id = "status", class = "status"),
            tags$select(id = "lang", class = "lang",
                        tags$option(value = "en", "EN"), tags$option(value = "fr", "FR")))),
      tags$nav(class = "tabs",
        tab("home", "tabHome", "Home", "active"),
        tab("diet", "tabDiet", "Diet"),
        tab("digestion", "tabDigestion", "Digestion bias", id = "digestionTab"),
        tab("foodweb", "tabFood", "Food web")),
      div(class = "layout",
        tags$aside(class = "sidebar",
          div(class = "control", id = "predCtl",
              i18n(tags$label(`for` = "predator", "Predator"), "predator"), tags$select(id = "predator")),
          # food web controls
          ctl_select("fwFig", "fwFigL", "Figure type", "foodweb", TRUE),
          ctl_select("fwRank", "fwRankL", "Web rank", "foodweb", TRUE),
          ctl_select("fwCov", "fwCovL", "Split by covariate", "foodweb", TRUE),
          ctl_select("fwLevel", "fwLevelL", "Level", "foodweb", TRUE, box_id = "fwLevelBox"),
          ctl_radios("fwmode", "fwModeL", "Link value", list(
            c("occurrence", "mOcc", "Occurrence %"), c("weight", "mWeight", "Weight %"),
            c("number", "mNumber", "Number %", "fwNumberLabel"), c("count", "mCount", "Distinct items")),
            "occurrence", "foodweb", TRUE),
          ctl_select("fwTopN", "fwTopNL", "Top predators", "foodweb", TRUE),
          ctl_select("fwThresh", "fwThreshL", "Hide network links below", "foodweb", TRUE,
            tags$option(value = "0", "0%"), tags$option(value = "1", selected = NA, "1%"),
            tags$option(value = "2", "2%"), tags$option(value = "5", "5%")),
          hint("foodweb", "fwHint", paste("Rows are predators, columns are prey taxa at the",
            "chosen rank. Unidentified prey (NA) are left out of the web.")),
          # diet controls
          ctl_radios("mode", "currency", "Currency", list(
            c("count", "mCount", "Distinct items"), c("occurrence", "mOcc", "Occurrence %"),
            c("number", "mNumber", "Number %", "modeNumberLabel"), c("weight", "mWeight", "Weight %")),
            "occurrence", "diet"),
          ctl_select("facet", "facet", "Facet by covariate", "diet"),
          ctl_select("cross", "cross", "Cross with (2nd covariate)", "diet"),
          ctl_select("rank", "rank", "Importance table rank", "diet"),
          # digestion controls
          ctl_radios("dgmode", "dgCurrency", "Diagnostic currency", list(
            c("records", "dgRecords", "% of records"), c("weight", "dgWeight", "% of weight")),
            "records", "digestion", TRUE),
          ctl_select("dgFacet", "dgFacet", "Split by covariate", "digestion", TRUE),
          hint("diet", "hint", "Each percentage is a taxon's share within its own rank.", hidden = FALSE),
          hint("digestion", "dgHint", "Finest identified rank by digestion stage.")),
        tags$main(class = "content",
          tags$section(id = "home", class = "home"),
          tags$section(id = "learn", class = "learn", hidden = NA),
          div(id = "idcard", class = "idcard", hidden = NA),
          div(id = "plots", class = "plots"),
          div(id = "tableWrap", class = "table-wrap"),
          div(id = "digestion", class = "digestion-wrap", hidden = NA),
          div(id = "foodweb", class = "foodweb-wrap", hidden = NA),
          div(id = "rcode", class = "rcode", hidden = NA))))
  html <- c("<!DOCTYPE html>", '<html lang="en">', "<head>",
            vapply(head, function(x) paste0("  ", as.character(x)), ""), "</head>",
            as.character(body), "</html>")
  writeLines(enc2utf8(html), file, useBytes = TRUE)
  invisible(file)
}
