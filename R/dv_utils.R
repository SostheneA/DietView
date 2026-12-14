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

# Internal: the name of the sampling unit (spec$unit_label), singular (n = 1)
# or plural (n = 2), optionally capitalized. Old specs without the field read
# "stomach".
.dv_unit <- function(spec, n = 2L, cap = FALSE) {
  u <- spec$unit_label %||% "stomach"
  out <- if (n == 1L) u[1] else if (length(u) >= 2L) u[2] else paste0(u[1], "s")
  if (cap) paste0(toupper(substr(out, 1, 1)), substr(out, 2, nchar(out))) else out
}

# Map deprecated argument names (caught by `...`) onto their new names.
# `map` is c(old = "new"). Any other name in `dots` is an error, so that a
# typo is not swallowed silently by `...`.
.dv_renamed_args <- function(dots, map, fn) {
  if (!length(dots)) return(list())
  nm <- names(dots)
  if (is.null(nm) || any(!nzchar(nm)))
    stop("`", fn, "()` got an unnamed extra argument.", call. = FALSE)
  unknown <- setdiff(nm, names(map))
  if (length(unknown))
    stop("`", fn, "()` has no argument ",
         paste0("`", unknown, "`", collapse = ", "), ".", call. = FALSE)
  out <- list()
  for (o in nm) {
    new <- map[[o]]
    warning("`", fn, "(", o, " = )` is deprecated; use `", new, " = `.",
            call. = FALSE)
    out[new] <- list(dots[[o]])
  }
  out
}

# Internal: the name sent to WoRMS or GBIF for a prey label as written in a
# stomach table. The label shown to the user is not changed; only the query is.
#  * spaces are collapsed and an all-capitals name ("GADUS MORHUA", as in the
#    DAPSTOM export) is written "Gadus morhua";
#  * a trailing note in brackets is dropped: "Pseudocalanus elongatus
#    (female)" -> "Pseudocalanus elongatus"; a subgenus inside the name is kept;
#  * open nomenclature is cut to the genus: "Liparis sp.", "Ammodytes spp",
#    "Calanus cf. finmarchicus" -> "Liparis", "Ammodytes", "Calanus";
#  * a label naming two taxa ("Gadus morhua or G. ogac", "Sebastes/Helicolenus")
#    is cut to their shared genus when they share one, and is otherwise NA,
#    so that no fuzzy match picks one of the two at random.
.dv_query_name <- function(x) {
  x <- gsub("\\s+", " ", trimws(as.character(x)))
  x <- sub("\\s*\\?+$", "", x)                  # "Cottidae ?": doubt is not a name
  x[!is.na(x) & !nzchar(x)] <- NA
  up <- !is.na(x) & grepl("[A-Z]", x) & !grepl("[a-z]", x)
  x[up] <- paste0(substr(x[up], 1, 1), tolower(substring(x[up], 2)))
  x[up] <- gsub("\\(([a-z])", "(\\U\\1", x[up], perl = TRUE)
  x <- sub("\\s*\\([^()]*\\)$", "", x)
  # "Macropipus (Liocarcinus) depurator", "Sprattus (Clupea) sprattus": a
  # subgenus or former genus in brackets; WoRMS knows "Genus species" and
  # follows a synonym to the valid name
  x <- sub("^(\\S+)\\s*\\([^()]+\\)\\s+(\\S.*)$", "\\1 \\2", x)
  # "Copepoda-Calanoida", "Brachyura-Cancridea": group, then finer group
  hy <- !is.na(x) & grepl("^[A-Z][a-z]+-[A-Za-z][a-z]+$", x)
  x[hy] <- sub("^(\\w)", "\\U\\1", sub("^.*-", "", x[hy]), perl = TRUE)
  # "Osteichthys - Teleostei": the finer group is written last
  x <- sub("^.*\\s-\\s", "", x)
  x <- sub("^(\\w)", "\\U\\1", x, perl = TRUE)
  # "unident. Pleuronectidae": an unidentified member of a named taxon
  x <- sub("^(unident\\.?|unidentified|unid\\.?|indet\\.?|other)\\s+(?=(?-i)[A-Z][a-z])", "", x,
           ignore.case = TRUE, perl = TRUE)
  # unidentified material is not a taxon name: never sent to a fuzzy matcher
  x[grepl(.DV_NOT_A_NAME, x, ignore.case = TRUE)] <- NA
  two <- !is.na(x) & grepl("\\s(or|OR|Or)\\s|\\s?/\\s?", x)
  if (any(two)) {
    x[two] <- vapply(strsplit(x[two], "\\s(?:or|OR|Or)\\s|\\s?/\\s?", perl = TRUE),
      function(p) {
        p <- trimws(p); g <- sub("\\s.*$", "", p)
        g1 <- g[1]
        same <- vapply(g, function(z) z == g1 ||
          (grepl("^[A-Z]\\.$", z) && substr(z, 1, 1) == substr(g1, 1, 1)), logical(1))
        if (all(same) && grepl("^[A-Z][a-z]+$", g1)) g1 else NA_character_
      }, character(1))
  }
  cf <- !is.na(x) & grepl("\\s(cf|aff|nr)\\.?(\\s|$)", x)
  x[cf] <- sub("\\s.*$", "", x[cf])
  x <- sub("\\s+(sp|spp|ssp|indet|species|sp\\. ?[A-Za-z0-9]+)\\.?$", "", x, ignore.case = TRUE)
  # anglicised family names: "Cyclopterid", "Pleuronectid" -> "...idae"
  fam <- !is.na(x) & grepl("^[A-Z][a-z]+id$", x)
  x[fam] <- paste0(x[fam], "ae")
  x[!is.na(x) & !nzchar(x)] <- NA
  x
}

# Internal: is a fuzzy (TAXAMATCH) hit an acceptable spelling of the query?
# A fuzzy matcher will always return something close; we keep it only when it
# is the same kind of name: as many words, the same family-group or ordinal
# ending (-idae, -inae, -oidea, -iformes), the same first letter, and at most
# one edit in four characters; names under six characters are never fuzzy
# matched. "Pholididae" -> "Pholadidea" (a bivalve), "Lamprey" -> "Lampea" (a
# ctenophore) and "Mud" -> "Mus" (a polychaete) are refused.
.dv_fuzzy_ok <- function(query, hit) {
  if (is.na(query) || is.na(hit) || !nzchar(hit)) return(FALSE)
  q <- tolower(trimws(query)); h <- tolower(trimws(.dv_drop_subgenus(hit)))
  if (nchar(q) < 6) return(FALSE)              # "Mud" -> "Mus": too short to tell
  nw <- function(z) length(strsplit(z, "\\s+")[[1]])
  if (nw(q) != nw(h)) return(FALSE)
  if (substr(q, 1, 1) != substr(h, 1, 1)) return(FALSE)
  suf <- "(idae|inae|oidea|iformes|ini)$"
  if (grepl(suf, q) != grepl(suf, h)) return(FALSE)
  if (grepl(suf, q) && sub(paste0("^.*", suf), "\\1", q) != sub(paste0("^.*", suf), "\\1", h))
    return(FALSE)
  utils::adist(q, h)[1, 1] <= max(1, floor(nchar(q) / 4))
}

.DV_NOT_A_NAME <- paste0("^(empty|unidentified|unident\\.?|unknown|digested|remains|",
                         "other|misc|miscellaneous|fish|debris|detritus|mucus|sand|stones?|",
                         "plant material|bait|parasites?|rocks?|gut|unreadable|plastic|stomach)\\b")

# Internal: warn about labels that name two taxa with no shared genus.
.dv_warn_ambiguous <- function(raw, query) {
  amb <- unique(raw[!is.na(raw) & nzchar(raw) & is.na(query) &
                    !grepl(.DV_NOT_A_NAME, raw, ignore.case = TRUE)])
  if (length(amb))
    warning(length(amb), " prey name(s) name more than one taxon and were not looked up ",
            "(e.g. ", paste0("'", utils::head(amb, 3), "'", collapse = ", "),
            "); they stay unresolved. Give them one name to place them.", call. = FALSE)
  invisible(amb)
}

# Internal: individual stomachs held by each sample (dv_spec(n_pooled = )),
# named by sample id; 1 where the pool size is missing. dv_validate() refuses
# a value that changes within a sample; the maximum is only a safeguard for a
# prep built by hand.
.dv_pool_sizes <- function(data, spec) {
  sid <- as.character(data[[spec$stomach]])
  if (is.null(spec$n_pooled) || !spec$n_pooled %in% names(data))
    return(stats::setNames(rep(1, length(unique(sid))), unique(sid)))
  np <- .dv_as_num(data[[spec$n_pooled]]); np[is.na(np)] <- 1
  m <- tapply(np, sid, max)
  stats::setNames(as.numeric(m), names(m))
}
