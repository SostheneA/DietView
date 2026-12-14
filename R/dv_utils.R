# Internal helpers -------------------------------------------------------------

.dv_titlecase <- function(x) {
  gsub("(^|[[:space:]])([[:alpha:]])", "\\1\\U\\2", x, perl = TRUE)
}

.dv_slugify <- function(x) tolower(gsub("[^A-Za-z0-9]+", "_", x))

# Null default (base R has it only from 4.4.0).
`%||%` <- function(a, b) if (is.null(a)) b else a

# Replace NA / "" by the explicit "NA" category (character).
.dv_fill_na <- function(x) {
  v <- as.character(x)
  v[is.na(v) | v == ""] <- "NA"
  v
}

# Lineage gaps: a rank the reference taxonomy does not define for a group
# (e.g. many polychaete families have no order in WoRMS) above a rank that is identified. They are labelled
# "<nearest named ancestor> (no <rank>)" and drawn gray, not white.
.DV_GAP_COLOR <- "#D9D9D9"

.dv_gap_label <- function(ancestor, rank) {
  rank <- tolower(rank)
  ifelse(is.na(ancestor) | ancestor == "",
         paste0("(no ", rank, ")"),
         paste0(ancestor, " (no ", rank, ")"))
}

.dv_is_gap <- function(x) {
  x <- as.character(x)
  !is.na(x) & grepl("^(.+ )?\\(no [a-z_]+\\)$", x)
}

# Internal: one rank given as its column name ("class") or display label
# ("Class"), case-insensitive and trimmed; returns the matching element of
# `ranks`.
.dv_match_rank <- function(rank, ranks, arg = "rank") {
  valid <- paste(ranks, collapse = ", ")
  if (length(rank) != 1L || is.na(rank))
    stop("`", arg, "` must be a single rank, one of: ", valid, ".", call. = FALSE)
  hit <- match(tolower(trimws(as.character(rank))), tolower(trimws(ranks)))
  if (is.na(hit))
    stop("Unknown `", arg, "` \"", rank, "\". Use one of: ", valid, ".", call. = FALSE)
  ranks[hit]
}

# A join key as text. Whole numbers are written without scientific notation,
# so that a double 100000 ("1e+05" with as.character()) matches an integer
# 100000L ("100000").
.dv_key_chr <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  if (is.numeric(x)) {
    x <- as.double(x)
    return(ifelse(is.na(x), NA_character_,
                  ifelse(is.finite(x) & x == round(x), sprintf("%.0f", x),
                         as.character(x))))
  }
  trimws(as.character(x))
}

# Order of the levels of a stratum (period, year, area): factor levels as
# given; numbers, dates and times in their own order; text that is all
# numbers ("1", "2", "10") in numeric order, not "1", "10", "2"; other text
# alphabetically. Returned as character.
.dv_level_order <- function(x) {
  x <- x[!is.na(x)]
  if (is.factor(x)) return(levels(droplevels(x)))
  if (is.numeric(x) || inherits(x, c("Date", "POSIXt"))) return(as.character(sort(unique(x))))
  u <- unique(as.character(x))
  num <- suppressWarnings(as.numeric(u))
  if (length(u) && !anyNA(num)) u[order(num)] else sort(u)
}

# Panels of a stratum: its levels in .dv_level_order(), then "NA" when some
# values are missing (NA, "" or "NA") and `show_na` is TRUE.
.dv_strata_levels <- function(x, show_na = FALSE) {
  v <- as.character(x)
  miss <- is.na(v) | v == "" | v == "NA"
  c(.dv_level_order(if (is.factor(x)) droplevels(x[!miss]) else x[!miss]),
    if (show_na && any(miss)) "NA")
}

# Numeric value of a column. Factors go through their labels, not their level
# codes; values that are not numbers become NA.
.dv_as_num <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  suppressWarnings(as.numeric(x))
}

# A taxon label as one component of a node id: "|" is the rank separator, so
# it is replaced by a broken bar.
.dv_id_part <- function(x) gsub("|", "\u00a6", as.character(x), fixed = TRUE)

.dv_empty_tree <- function() {
  out <- data.frame(
    id = character(0), label = character(0), parent = character(0),
    rank = character(0), value_item = numeric(0), value_occ = numeric(0), value_w = numeric(0),
    pct_occ = numeric(0), pct_w = numeric(0), stringsAsFactors = FALSE
  )
  class(out) <- c("dietview_tree", "data.frame")
  out
}

.dv_pct_fmt <- function(x) {
  ifelse(is.na(x), "n/a", paste0(formatC(x, format = "f", digits = 1), "%"))
}

#' Build a color dictionary for taxon labels
#'
#' Every distinct taxon label gets one flat color from the d3 category-20 set,
#' at every rank, with no shading by lineage: this is DietView's default (used
#' by [dv_sunburst()], [dv_export_dashboard()] and [run_dietview()]).
#' Labels are sorted before colors are assigned, so a label gets the same color
#' whatever the order of `labels`; build the dictionary from the pooled tree to
#' give a taxon the same color in every panel. The palette cycles after 20
#' colors, so in a large survey several taxa share a color. The unidentified
#' (`"NA"`) category is always white; the sunburst draws a gray outline around
#' every wedge so white wedges stay visible. Lineage gaps (labels such as
#' `"Polychaeta (no order)"`, see the `gaps` argument of [dv_prepare()]) are
#' light gray.
#'
#' @param labels Character vector of taxon labels (any rank).
#' @param palette Colors to cycle through. Defaults to a d3 category-20 set.
#' @return A named character vector mapping label -> hex color.
#' @examples
#' dv_palette(c("Teleostei", "Malacostraca", "Polychaeta", "NA"))
#' @export
dv_palette <- function(labels, palette = .DV_D3) {
  labels <- sort(unique(as.character(labels)))
  gap    <- labels[.dv_is_gap(labels)]
  normal <- labels[labels != "NA" & !is.na(labels) & !.dv_is_gap(labels)]
  cols <- stats::setNames(rep(palette, length.out = length(normal)), normal)
  cols[gap] <- .DV_GAP_COLOR
  cols["NA"] <- "#FFFFFF"
  cols
}

# Internal: make the colors of the labels drawn in one figure distinct.
# `colors` is a label-keyed palette (from dv_palette(), which cycles through
# 20 colors over every label of the data, so two prey drawn side by side can
# share one). Labels are taken in order of priority: each keeps its color
# from `colors` unless an earlier label already uses it; then it takes the
# first color of `palette` not used by any label drawn. A prey therefore keeps
# its common color whenever it can. With more labels than colors, the
# remaining labels keep their color.
.dv_distinct_colors <- function(colors, labels, palette = .DV_D3) {
  labels <- unique(as.character(labels))
  labels <- labels[labels %in% names(colors)]
  used <- character(0)
  for (l in labels) {
    if (colors[[l]] %in% used) {
      free <- setdiff(palette, c(used, colors[labels]))
      if (length(free)) colors[[l]] <- free[[1]]
    }
    used <- c(used, colors[[l]])
  }
  colors
}

# Internal: the name of the sampling unit, singular (n = 1) or plural (n = 2),
# optionally capitalized: "stomach(s)". `spec` is kept as an argument so the
# unit can be made configurable again.
.dv_unit <- function(spec, n = 2L, cap = FALSE) {
  out <- if (n == 1L) "stomach" else "stomachs"
  if (cap) paste0(toupper(substr(out, 1, 1)), substr(out, 2, nchar(out))) else out
}
