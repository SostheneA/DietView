#' Prepare a diet table for DietView (validate + add taxa)
#'
#' Validates the long table with [dv_validate()] and attaches the taxonomic
#' lineage for the declared ranks. The taxonomy can come from:
#' \itemize{
#'   \item `"columns"` - the rank columns are already in `data`;
#'   \item `"worms"`   - fetch the lineage from WoRMS by AphiaID/name (marine
#'     prey; see [dv_taxonomy_worms()]);
#'   \item `"table"`   - join a lineage table you supply via `lineage`;
#'   \item `"auto"`    - use columns if present, else `lineage` if given, else WoRMS.
#' }
#' Ranks that cannot be resolved are kept as `NA` and later shown as an explicit
#' unidentified category below the deepest identified rank; it is never dropped.
#'
#' With `taxonomy = "worms"`, each record is keyed by its AphiaID when it has
#' one and by its own prey name otherwise, so records without an AphiaID never
#' share a lineage by accident. Records with neither key stay fully
#' unidentified, with a warning.
#'
#' Some groups have no taxon at a rank in WoRMS: several polychaete families
#' have no order, lancelets have no order and Priapulida have no class. A record
#' identified below such a rank would otherwise sit under an `"NA"` node there
#' and look unidentified. With `gaps = "label"` (the default) that empty rank is
#' filled with `"<nearest named ancestor> (no <rank>)"`, e.g.
#' `"Polychaeta (no order)"` above Opheliidae; the sunburst draws it gray, not
#' white, and its records no longer inflate the unidentified share of that
#' rank. Only ranks with an identified rank below them are filled: a record
#' identified to class and no further keeps `NA` at order, family, genus and
#' species, because it is truly unidentified there. The number of filled cells
#' per rank is stored in the attribute `lineage_gaps`.
#'
#' With `taxonomy = "table"`, the lineage table must hold each key once (a
#' duplicated key is an error), and prey keys absent from the table are reported
#' with a warning before their records are treated as fully unidentified.
#'
#' @param data A data.frame (the long diet table).
#' @param spec A `dietview_spec` from [dv_spec()].
#' @param taxonomy One of "auto", "columns", "worms", "table".
#' @param lineage For `taxonomy = "table"`: a data.frame with a key column
#'   (`prey_id` or `prey_name`, matching your spec) plus one column per rank.
#' @param fuzzy For `taxonomy = "worms"`: when the exact name fails, try
#'   fuzzy matching (WoRMS TAXAMATCH; default `TRUE`). Fuzzy hits are
#'   flagged, never silent: review them with [dv_taxonomy_report()].
#' @param marine_only For `taxonomy = "worms"`: restrict name matching to
#'   marine taxa (default `TRUE`). Set `FALSE` for freshwater or terrestrial
#'   prey.
#' @param cache_dir Cache directory for the WoRMS lookups. `NULL` disables caching.
#' @param cache_max_age For the WoRMS path: cached lookups older than this many
#'   days are fetched again (default 180). See [dv_taxonomy_worms()].
#' @param strict_covariates Passed to [dv_validate()]: if `TRUE` (default) a
#'   declared covariate missing from `data` is an error; if `FALSE` it is dropped
#'   from the returned spec with a warning.
#' @param gaps How to show a rank that has no taxon in the lineage between two
#'   identified ranks: `"label"` (default) fills it with
#'   `"<ancestor> (no <rank>)"`, e.g. `"Polychaeta (no order)"`; `"keep"` leaves
#'   it `NA`, so its records sit under the unidentified node of that rank.
#' @param verbose Print progress and the validation summary.
#' @return An object of class `dietview_prep`: a list with `data`, `spec` (minus
#'   any dropped covariates), `ranks`, `taxonomy_source` (the taxonomy path
#'   actually used) and `taxonomy_log`. When `taxonomy = "worms"`,
#'   `taxonomy_log` is the per-prey provenance table, with the attributes
#'   `retrieved` (time of the run), `source` (`"WoRMS"`) and `worrms_version`;
#'   otherwise it is `NULL`. Its ID column is `aphia_used`.
#'   The attribute `lineage_gaps` is a named integer vector: the number of
#'   records whose rank was filled as a lineage gap, per rank, and
#'   `lineage_completed` the number of missing ancestors filled from the other
#'   records of the same taxon, per rank.
#' @examples
#' # the standard set-up: public ICES data, non-food items and nematodes dropped
#' phylum <- ices_lineage$phylum[match(ices_diet$prey_aphia_id, ices_lineage$prey_aphia_id)]
#' dat <- ices_diet[ices_diet$item_type != "non_food" & !phylum %in% "Nematoda", ]
#' spec <- dv_spec(
#'   predator       = "predator_common",
#'   predator_latin = "predator_latin",
#'   stomach        = "stomach_id",
#'   prey_id        = "prey_aphia_id",
#'   prey_name      = "prey_name",
#'   weight         = "prey_weight_g",
#'   count          = "prey_count",
#'   digestion      = "digestion_label",
#'   covariates     = c("region", "year", "quarter")
#' )
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = ices_lineage,
#'                    verbose = FALSE)
#' prep
#' \dontrun{
#' # online: resolve prey against WoRMS (needs 'worrms' + internet)
#' prep_worms <- dv_prepare(dat, spec, taxonomy = "worms")
#' }
#' @export
dv_prepare <- function(data, spec,
                       taxonomy = c("auto", "columns", "worms", "table"),
                       lineage = NULL,
                       fuzzy = TRUE,
                       marine_only = TRUE,
                       cache_dir = tools::R_user_dir("DietView", "cache"),
                       cache_max_age = 180,
                       strict_covariates = TRUE,
                       gaps = c("label", "keep"),
                       verbose = TRUE) {
  taxonomy <- match.arg(taxonomy)
  gaps <- match.arg(gaps)
  checked <- dv_validate(data, spec, strict_covariates = strict_covariates,
                         quiet = !verbose)
  spec <- attr(checked, "dv_spec")
  data <- as.data.frame(data)
  ranks <- spec$ranks
  tax_log <- NULL

  if (taxonomy == "auto") {
    if (all(ranks %in% names(data))) taxonomy <- "columns"
    else if (!is.null(lineage))      taxonomy <- "table"
    else                             taxonomy <- "worms"
    if (verbose) message("taxonomy = 'auto' -> using '", taxonomy, "'")
  }

  if (taxonomy == "columns") {
    miss <- setdiff(ranks, names(data))
    if (length(miss)) {
      stop("taxonomy = 'columns' but these rank columns are absent: ",
           paste(miss, collapse = ", "),
           ". Use 'worms' or 'table' to add them.", call. = FALSE)
    }

  } else if (taxonomy == "table") {
    if (is.null(lineage)) stop("taxonomy = 'table' needs a `lineage` data.frame.", call. = FALSE)
    lineage <- as.data.frame(lineage)
    key <- if (!is.null(spec$prey_id) && spec$prey_id %in% names(lineage)) spec$prey_id
    else if (!is.null(spec$prey_name) && spec$prey_name %in% names(lineage)) spec$prey_name
    else stop("`lineage` must contain the prey_id or prey_name key column.", call. = FALSE)
    miss <- setdiff(ranks, names(lineage))
    if (length(miss)) stop("`lineage` is missing rank columns: ",
                           paste(miss, collapse = ", "), call. = FALSE)
    if (!key %in% names(data))
      stop("The lineage key column `", key, "` is not in `data`.", call. = FALSE)

    lk <- .dv_key_chr(lineage[[key]])
    dk <- .dv_key_chr(data[[key]])
    dup <- unique(lk[duplicated(lk) & !is.na(lk)])
    if (length(dup))
      stop("`lineage` has ", length(dup), " duplicated key(s), e.g. ",
           paste(utils::head(dup, 3), collapse = ", "), call. = FALSE)
    # incomparables = NA: a record without a key never inherits the lineage of
    # a lineage row without a key
    idx <- match(dk, lk, incomparables = NA)
    absent <- unique(dk[is.na(idx) & !is.na(dk)])
    if (length(absent))
      warning(length(absent), " prey key(s) are absent from `lineage` (e.g. ",
              paste(utils::head(absent, 3), collapse = ", "),
              "); their records are treated as fully unidentified.", call. = FALSE)
    for (r in ranks) data[[r]] <- lineage[[r]][idx]

  } else if (taxonomy == "worms") {
    n <- nrow(data)
    rec_id <- if (!is.null(spec$prey_id) && spec$prey_id %in% names(data))
      .dv_valid_aphia(data[[spec$prey_id]]) else rep(NA_integer_, n)
    rec_nm <- if (!is.null(spec$prey_name) && spec$prey_name %in% names(data))
      trimws(as.character(data[[spec$prey_name]])) else rep(NA_character_, n)

    # one key per record: the AphiaID when there is one, otherwise the name
    rec_key <- ifelse(!is.na(rec_id), paste0("id:", rec_id),
               ifelse(!is.na(rec_nm) & nzchar(rec_nm),
                      paste0("nm:", tolower(rec_nm)), NA_character_))
    first <- which(!is.na(rec_key) & !duplicated(rec_key))
    keys  <- data.frame(key = rec_key[first], prey_id = rec_id[first],
                        prey_name = rec_nm[first], stringsAsFactors = FALSE)

    keys <- dv_taxonomy_worms(keys, ranks = ranks, cache_dir = cache_dir,
                              fuzzy = fuzzy, marine_only = marine_only,
                              cache_max_age = cache_max_age, verbose = verbose)
    id_col <- "aphia_used"
    idx <- match(rec_key, keys$key)              # records without a key stay NA
    for (r in ranks) data[[r]] <- keys[[r]][idx]

    # provenance log: how each prey was matched, and how many records it affects
    key_f <- factor(rec_key, levels = keys$key)  # levels are unique by construction
    names_seen <- tapply(rec_nm, key_f, function(z)
      paste(sort(unique(stats::na.omit(z))), collapse = " | "))
    tax_log <- data.frame(
      prey_name    = keys$prey_name,
      prey_id      = keys$prey_id,
      names_seen   = as.character(names_seen),   # >1 name under one AphiaID: check it
      match_type   = keys$match_type,
      name_check   = keys$name_check,
      matched_name = keys$matched_name,
      used_id      = keys[[id_col]],
      n_candidates = keys$n_candidates,
      homonym      = keys$homonym,
      lineage_ok   = keys$lineage_ok,
      retrieved    = keys$retrieved,
      n_records    = as.integer(table(key_f)),
      stringsAsFactors = FALSE
    )
    names(tax_log)[names(tax_log) == "used_id"] <- id_col
    tax_log <- cbind(tax_log, keys[, ranks, drop = FALSE])
    attr(tax_log, "retrieved") <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
    attr(tax_log, "source")    <- "WoRMS"
    attr(tax_log, "worrms_version") <- as.character(utils::packageVersion("worrms"))

    n_nokey <- sum(is.na(rec_key))
    if (n_nokey) warning(n_nokey, " record(s) have neither a prey ID nor a prey ",
                         "name; they are kept as fully unidentified.", call. = FALSE)
  }

  # normalise the string "NA" (from CSVs) to real NA in rank columns
  for (r in ranks) {
    v <- as.character(data[[r]]); v[v == "NA" | v == ""] <- NA
    data[[r]] <- v
  }

  # one taxon, one lineage: a record whose ancestor is missing takes it from
  # the other records of the same taxon, when they all agree on it
  lc <- .dv_complete_lineage(data, ranks)
  data <- lc$data
  if (verbose && sum(lc$filled) > 0) {
    nz <- lc$filled[lc$filled > 0]
    message("Completed ", sum(lc$filled), " missing ancestor(s) from the other records of the ",
            "same taxon: ", paste0(names(nz), "=", nz, collapse = ", "), ".")
  }

  n_gap <- stats::setNames(integer(length(ranks)), ranks)
  if (gaps == "label") {
    data <- .dv_fill_gaps(data, ranks)
    n_gap <- attr(data, "lineage_gaps"); attr(data, "lineage_gaps") <- NULL
    if (verbose && sum(n_gap) > 0) {
      nz <- n_gap[n_gap > 0]
      message("Filled ", sum(n_gap), " lineage gap(s) (rank absent in the taxonomy): ",
              paste0(names(nz), "=", nz, collapse = ", "),
              ". They are shown as '<parent> (no <rank>)', not as unidentified.")
    }
  }

  out <- list(data = data, spec = spec, ranks = ranks,
              taxonomy_source = taxonomy, taxonomy_log = tax_log)
  class(out) <- "dietview_prep"
  attr(out, "lineage_gaps") <- n_gap
  attr(out, "lineage_completed") <- lc$filled
  out
}

# Internal: a taxon keeps one lineage. When a record names a taxon at rank j
# but lacks an ancestor at a coarser rank i, and every other record of that
# taxon that has rank i agrees on one value, the missing ancestor is filled
# with it. A taxon whose records disagree (a homonym, or an error to check
# with dv_check_lineage()) is left as it is. Without this, "Gadidae" under
# Chordata and "Gadidae" with an unknown phylum would be two taxa in every
# table and figure. Returns list(data, filled = cells filled per rank).
.dv_complete_lineage <- function(data, ranks) {
  K <- length(ranks)
  filled <- stats::setNames(integer(K), ranks)
  if (K < 2L || !nrow(data)) return(list(data = data, filled = filled))
  for (j in K:2) {
    lab <- as.character(data[[ranks[j]]])
    has <- !is.na(lab) & lab != ""
    if (!any(has)) next
    for (i in seq_len(j - 1L)) {
      anc <- as.character(data[[ranks[i]]])
      known <- !is.na(anc) & anc != ""
      miss <- has & !known
      if (!any(miss)) next
      both <- has & known
      if (!any(both)) next
      vals <- tapply(anc[both], lab[both], function(z) { u <- unique(z); if (length(u) == 1L) u else NA_character_ })
      fill <- vals[lab[miss]]
      ok <- !is.na(fill)
      if (any(ok)) {
        anc[which(miss)[ok]] <- fill[ok]
        data[[ranks[i]]] <- anc
        filled[i] <- filled[i] + sum(ok)
      }
    }
  }
  list(data = data, filled = filled)
}

# Internal: fill each empty rank that has an identified rank below it with
# "<nearest named coarser label> (no <rank>)". Trailing empty ranks stay NA.
# The number of filled cells per rank is returned as attr "lineage_gaps".
.dv_fill_gaps <- function(data, ranks) {
  K <- length(ranks); n <- nrow(data)
  n_gap <- stats::setNames(integer(K), ranks)
  finer <- rep(FALSE, n)
  has_finer <- vector("list", K)
  for (j in rev(seq_len(K))) {
    has_finer[[j]] <- finer
    v <- as.character(data[[ranks[j]]])
    finer <- finer | (!is.na(v) & v != "")
  }
  anc <- rep(NA_character_, n)
  for (j in seq_len(K)) {
    v <- as.character(data[[ranks[j]]])
    fill <- (is.na(v) | v == "") & has_finer[[j]]
    if (any(fill)) {
      v[fill] <- .dv_gap_label(anc[fill], ranks[j])
      data[[ranks[j]]] <- v
      n_gap[j] <- sum(fill)
    }
    real <- !is.na(v) & v != "" & !.dv_is_gap(v)
    anc[real] <- v[real]
  }
  attr(data, "lineage_gaps") <- n_gap
  data
}

# Match types written by dv_taxonomy_worms(), in display order.
.DV_MATCH_TYPES <- c("id", "id_synonym", "id_unchecked", "id_fallback_name",
                     "exact", "fuzzy", "unresolved")

#' @export
print.dietview_prep <- function(x, ...) {
  cat("<dietview_prep>\n")
  cat("  records   :", nrow(x$data), "\n")
  cat(sprintf("  %-10s:", .dv_unit(x$spec, 2L)), length(unique(x$data[[x$spec$stomach]])), "\n")
  cat("  predators :", length(unique(x$data[[x$spec$predator]])), "\n")
  cat("  ranks     :", paste(x$ranks, collapse = " > "), "\n")
  cat("  covariates:", paste(x$spec$covariates, collapse = ", "), "\n")
  if (!is.null(x$taxonomy_source))
    cat("  source    :", x$taxonomy_source, "\n")
  if (!is.null(x$taxonomy_log)) {
    tb <- table(factor(x$taxonomy_log$match_type, levels = .DV_MATCH_TYPES))
    cat("  taxonomy  : ", paste(sprintf("%s=%d", names(tb), as.integer(tb)),
                                collapse = ", "), "\n", sep = "")
    if (nrow(.dv_review_rows(x$taxonomy_log)) > 0)
      cat("              review: dv_taxonomy_report(prep)\n")
  }
  invisible(x)
}

# Internal: AphiaIDs as integers. A value that is not a positive whole number
# (123.7, -5, "abc") becomes NA, so that the record is looked up by its name
# instead of being truncated to another AphiaID (as.integer(123.7) is 123).
.dv_valid_aphia <- function(x) {
  num <- suppressWarnings(as.numeric(as.character(x)))
  ok <- is.finite(num) & num > 0 & num == round(num) & num <= .Machine$integer.max
  out <- rep(NA_integer_, length(x))
  out[ok] <- as.integer(num[ok])
  out
}
