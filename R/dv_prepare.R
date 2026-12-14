#' Prepare a diet table for DietView (validate + add taxa)
#'
#' Validates the long table with [dv_validate()] and attaches the taxonomic
#' lineage for the declared ranks. The taxonomy can come from:
#' \itemize{
#'   \item `"columns"` - the rank columns are already in `data`;
#'   \item `"worms"`   - fetch the lineage from WoRMS by AphiaID/name (marine
#'     prey; see [dv_taxonomy_worms()]);
#'   \item `"gbif"`    - fetch the lineage from the GBIF Backbone Taxonomy by
#'     GBIF taxon key/name (all kingdoms, terrestrial and freshwater prey; a
#'     frozen checklist, see [dv_taxonomy_gbif()]);
#'   \item `"table"`   - join a lineage table you supply via `lineage`;
#'   \item `"auto"`    - use columns if present, else `lineage` if given, else WoRMS.
#' }
#' Ranks that cannot be resolved are kept as `NA` and later shown as an explicit
#' unidentified category below the deepest identified rank; it is never dropped.
#'
#' With `taxonomy = "worms"` or `"gbif"`, each record is keyed by its AphiaID
#' (or GBIF taxon key) when it has one and by its own prey name otherwise, so records without an AphiaID never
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
#' One taxon keeps one lineage: when a record names a taxon (say the family
#' Gadidae) but lacks one of its ancestors (the phylum), and every other
#' record of that taxon that has this rank agrees on one value, the missing
#' ancestor is filled with it, so the taxon is not split into two in tables
#' and figures. A taxon whose records disagree (a true homonym, or an error to
#' check with [dv_check_lineage()]) is left as it is. The number of cells
#' filled per rank is stored in the attribute `lineage_completed`.
#'
#' @section Zeros and missing values:
#' A missing weight or count (`NA`) means "not measured", never 0: every
#' share in weight or number is a share of the measured records, and a prey
#' never measured in a group gets `NA`, not 0 (see [dv_composition()]).
#' With `weight_type = "reads"`, `"rra"` or `"proportion"`, a value of 0 is a
#' taxon that was not detected in the sample: those rows are removed before
#' anything is computed (`prep$zero_removed` counts them), so they do not
#' count as detections in %FO, links or overlaps, and a sample left with no
#' detection is set aside in `prep$empty` (`reason = "no detection"`). With
#' `weight_type = "estimated"`, zeros are kept (a source the model rejected),
#' a missing contribution or a consumer whose contributions are all 0 is an
#' error, and a consumer whose contributions sum to less than 0.99 gets a
#' warning.
#'
#' @param data A data.frame (the long diet table).
#' @param spec A `dietview_spec` from [dv_spec()].
#' @param taxonomy One of "auto", "columns", "worms", "gbif", "table". `"auto"`
#'   never picks `"gbif"`: ask for it explicitly.
#' @param lineage For `taxonomy = "table"`: a data.frame with a key column
#'   (`prey_id` or `prey_name`, matching your spec) plus one column per rank.
#' @param fuzzy For `taxonomy = "worms"` or `"gbif"`: when the exact name
#'   fails, try fuzzy matching (WoRMS TAXAMATCH, or GBIF fuzzy matching;
#'   default `TRUE`). Fuzzy hits are flagged, never silent: review them with
#'   [dv_taxonomy_report()].
#' @param kingdom For `taxonomy = "gbif"`: an optional kingdom hint, e.g.
#'   `"Animalia"`. See [dv_taxonomy_gbif()].
#' @param marine_only For `taxonomy = "worms"`: restrict name matching to
#'   marine taxa (default `TRUE`). Set `FALSE` for freshwater or terrestrial
#'   prey; for diets that are mostly non-marine, `taxonomy = "gbif"` is usually
#'   the better source.
#' @param cache_dir Cache directory for the WoRMS and GBIF paths. `NULL` disables caching.
#' @param cache_max_age For the WoRMS and GBIF paths: cached lookups older than this many
#'   days are fetched again (default 180). See [dv_taxonomy_worms()].
#' @param strict_covariates Passed to [dv_validate()]: if `TRUE` (default) a
#'   declared covariate missing from `data` is an error; if `FALSE` it is dropped
#'   from the returned spec with a warning.
#' @param gaps How to show a rank that has no taxon in the lineage between two
#'   identified ranks: `"label"` (default) fills it with
#'   `"<ancestor> (no <rank>)"`, e.g. `"Polychaeta (no order)"`; `"keep"` leaves
#'   it `NA`, so its records sit under the unidentified node of that rank.
#' @param empty Marks the empty stomachs, so they are not read as a prey. Either
#'   the label(s) that the prey name column uses for an empty stomach (e.g.
#'   `"Empty"`; matched without regard to case or surrounding spaces), or the
#'   name of a logical column of `data` that is `TRUE` on the row standing for
#'   an empty stomach. Those rows are taken out of `data` and kept in
#'   `prep$empty`, one row per empty stomach, so the diet shares and the %FO
#'   are computed over the stomachs that held food, and [dv_summary()] reports
#'   `n_empty` and `pct_empty`. A stomach with both an empty row and prey
#'   records keeps its prey records, with a warning. With `empty = NULL`
#'   (default) nothing is set aside, and a warning is given if the prey names
#'   contain "empty".
#' @param exclude Items that are not food, to take out before any share is
#'   computed: stones, plastic, bait, "Gut everted", parasites ("Trematoda",
#'   "Nematoda", "Hirudinella")... Each value is matched, without regard to
#'   case, against the prey name and every rank column once the taxonomy is
#'   attached, so a whole class or phylum can be named. The removed records are
#'   counted in `prep$excluded`; a stomach left with nothing is kept apart from
#'   the stomachs observed empty (`prep$empty`, with
#'   `reason = "only excluded items"`; see [dv_summary()]). Exclusion comes before
#'   the reads are turned into RRA.
#' @param verbose Print progress and the validation summary.
#' @return An object of class `dietview_prep`: a list with `data`, `spec` (minus
#'   any dropped covariates), `ranks`, `taxonomy_source` (the taxonomy path
#'   actually used), `taxonomy_log`, `empty` (the empty stomachs, or
#'   `NULL`), `excluded` (the records removed by `exclude`, per matched value,
#'   or `NULL`) and `zero_removed` (the rows with reads or proportions of 0
#'   removed as non-detections). When `taxonomy = "worms"` or `"gbif"`,
#'   `taxonomy_log` is the per-prey provenance table, with the attributes
#'   `retrieved` (time of the run), `source` (`"WoRMS"` or `"GBIF Backbone"`)
#'   and, for WoRMS, `worrms_version`; otherwise it is `NULL`. Its ID column is
#'   `aphia_used` for WoRMS and `gbif_key` for GBIF.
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
                       taxonomy = c("auto", "columns", "worms", "gbif", "table"),
                       lineage = NULL,
                       fuzzy = TRUE,
                       marine_only = TRUE,
                       cache_dir = tools::R_user_dir("DietView", "cache"),
                       cache_max_age = 180,
                       strict_covariates = TRUE,
                       gaps = c("label", "keep"),
                       verbose = TRUE,
                       kingdom = NULL,
                       empty = NULL,
                       exclude = NULL) {
  # the first eleven arguments keep their 0.1.0 positions
  taxonomy <- match.arg(taxonomy)
  gaps <- match.arg(gaps)
  em <- .dv_split_empty(as.data.frame(data), spec, empty)
  data <- em$data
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

  } else if (taxonomy %in% c("worms", "gbif")) {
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

    keys <- if (taxonomy == "worms")
      dv_taxonomy_worms(keys, ranks = ranks, cache_dir = cache_dir,
                        fuzzy = fuzzy, marine_only = marine_only,
                        cache_max_age = cache_max_age, verbose = verbose)
    else
      dv_taxonomy_gbif(keys, ranks = ranks, cache_dir = cache_dir,
                       fuzzy = fuzzy, kingdom = kingdom,
                       cache_max_age = cache_max_age, verbose = verbose)
    id_col <- if (taxonomy == "worms") "aphia_used" else "gbif_key"
    if (taxonomy == "worms" && marine_only && nrow(keys) >= 5 &&
        mean(keys$match_type == "unresolved") > 0.25)
      warning(sum(keys$match_type == "unresolved"), " of ", nrow(keys), " prey ",
              "names were not found in WoRMS (marine taxa). For terrestrial or ",
              "freshwater prey, use taxonomy = \"gbif\", or marine_only = FALSE.",
              call. = FALSE)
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
    if (taxonomy == "gbif") {
      tax_log$confidence     <- keys$confidence
      tax_log$low_confidence <- keys$low_confidence
    }
    tax_log <- cbind(tax_log, keys[, ranks, drop = FALSE])
    attr(tax_log, "retrieved") <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
    attr(tax_log, "source")    <- if (taxonomy == "worms") "WoRMS" else "GBIF Backbone"
    if (taxonomy == "worms")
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
  if (!is.null(exclude)) {
    ex <- .dv_apply_exclude(data, spec, ranks, exclude)
    data <- ex$data
    if (!is.null(ex$emptied))
      em$empty <- .dv_append_empty(em$empty, ex$emptied, "only excluded items")
    if (verbose)
      message(sum(ex$log$n_records), " record(s) excluded (",
              paste0(ex$log$matched, " = ", ex$log$n_records, collapse = ", "), ")",
              if (!is.null(ex$emptied))
                paste0("; ", nrow(ex$emptied), " ", .dv_unit(spec, 2L),
                       " left with only excluded items"), ".")
  }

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

  # reads and proportions: a value of 0 is a taxon not detected in the
  # sample, not a prey record; a sample left with nothing had no detection
  n_zero <- 0L
  if ((spec$weight_type %||% "mass") %in% c("reads", "rra", "proportion") &&
      !is.null(spec$weight)) {
    wv <- .dv_as_num(data[[spec$weight]])
    zero <- !is.na(wv) & wv == 0
    if (any(zero)) {
      st <- as.character(data[[spec$stomach]])
      gone <- setdiff(unique(st[zero]), unique(st[!zero]))
      if (length(gone)) {
        keep_cols <- intersect(c(spec$predator, spec$stomach, spec$covariates), names(data))
        e <- data[st %in% gone, keep_cols, drop = FALSE]
        e <- e[!duplicated(as.character(e[[spec$stomach]])), , drop = FALSE]
        em$empty <- .dv_append_empty(em$empty, e, "no detection")
      }
      n_zero <- sum(zero)
      data <- data[!zero, , drop = FALSE]; rownames(data) <- NULL
      if (verbose)
        message(n_zero, " record(s) with ", spec$weight, " = 0 removed: a taxon not detected ",
                "is not a prey record", if (length(gone))
                  paste0("; ", length(gone), " ", .dv_unit(spec, 2L),
                         " with no detection are counted as empty"), ".")
    }
  }
  if (identical(spec$weight_type, "rra") && !is.null(spec$weight)) {
    ra <- .dv_add_rra(data, spec)
    data <- ra$data; spec <- ra$spec
    if (verbose) message("Reads turned into relative read abundance per sample (column `",
                         spec$weight, "`).")
  }
  if ((spec$weight_type %||% "mass") %in% c("proportion", "estimated") && !is.null(spec$weight))
    .dv_check_proportion(data, spec)

  out <- list(data = data, spec = spec, ranks = ranks,
              taxonomy_source = taxonomy, taxonomy_log = tax_log,
              empty = em$empty,
              excluded = if (!is.null(exclude)) ex$log,
              zero_removed = n_zero)
  if (verbose && !is.null(em$empty))
    message(nrow(em$empty), " empty ", .dv_unit(spec, if (nrow(em$empty) == 1) 1L else 2L),
            " set aside: they count in dv_summary(), not in the diet shares.")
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

# Match types written by dv_taxonomy_worms() and dv_taxonomy_gbif(), in display
# order ("higherrank" is GBIF only).
.DV_MATCH_TYPES <- c("id", "id_synonym", "id_unchecked", "id_fallback_name",
                     "exact", "fuzzy", "higherrank", "unresolved")

#' @export
print.dietview_prep <- function(x, ...) {
  cat("<dietview_prep>\n")
  cat("  records   :", nrow(x$data), "\n")
  cat(sprintf("  %-10s:", .dv_unit(x$spec, 2L)), length(unique(x$data[[x$spec$stomach]])), "\n")
  if (!is.null(x$spec$n_pooled) && x$spec$n_pooled %in% names(x$data)) {
    np <- .dv_pool_sizes(x$data, x$spec)
    cat("  pooled    :", sum(np > 1), "sample(s) pool several stomachs;",
        sum(np), "individual stomachs in all\n")
  }
  if (!is.null(x$excluded))
    cat("  excluded  :", sum(x$excluded$n_records), "record(s) not food\n")
  if (!is.null(x$empty))
    cat(sprintf("  %-10s:", paste("empty", .dv_unit(x$spec, 2L))), nrow(x$empty), "(not in the shares)\n")
  cat("  predators :", length(unique(x$data[[x$spec$predator]])), "\n")
  cat("  ranks     :", paste(x$ranks, collapse = " > "), "\n")
  cat("  covariates:", paste(x$spec$covariates, collapse = ", "), "\n")
  wt <- x$spec$weight_type %||% "mass"
  if (!is.null(x$spec$weight) && wt != "mass")
    cat("  weight    :", .dv_wlabels(wt)$mode, "\n")
  if (!is.null(x$spec$merge_note))
    cat("  note      :", x$spec$merge_note, "\n")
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

# Internal: append rows to the table of empty units, with their reason.
.dv_append_empty <- function(empty, rows, reason) {
  if (is.null(rows) || !nrow(rows)) return(empty)
  rows$reason <- reason
  if (is.null(empty)) return(rows)
  if (!"reason" %in% names(empty)) empty$reason <- "empty"
  cols <- union(names(empty), names(rows))
  for (cl in setdiff(cols, names(empty))) empty[[cl]] <- NA
  for (cl in setdiff(cols, names(rows))) rows[[cl]] <- NA
  out <- rbind(empty[cols], rows[cols]); rownames(out) <- NULL
  out
}

# Internal: user-supplied proportions are taken as they are. Values outside
# [0, 1] are an error; samples summing to more than 1 (beyond rounding,
# 0.001) get a warning (they cannot be proportions of one diet). Nothing is
# rescaled. Estimated contributions are the output of a model: a missing
# value, or a consumer whose contributions are all 0, is an error, and a
# consumer whose contributions sum to less than 0.99 gets a warning (a
# source left out of the table).
.dv_check_proportion <- function(data, spec) {
  v <- .dv_as_num(data[[spec$weight]])
  est <- identical(spec$weight_type, "estimated")
  bad <- !is.na(v) & (v < 0 | v > 1)
  if (any(bad))
    stop(sum(bad), " value(s) of `", spec$weight, "` are outside [0, 1]: ",
         "weight_type = '", spec$weight_type, "' expects proportions, not reads or percentages.",
         call. = FALSE)
  sid <- as.character(data[[spec$stomach]])
  if (anyNA(v)) {
    if (est)
      stop(sum(is.na(v)), " estimated contribution(s) are missing (NA) in `", spec$weight,
           "`. A mixing model gives every source a value: check the export.", call. = FALSE)
    warning(sum(is.na(v)), " proportion(s) are missing (NA); they are treated as not ",
            "measured.", call. = FALSE)
  }
  tot <- tapply(ifelse(is.na(v), 0, v), sid, sum)
  over <- names(tot)[tot > 1.001]          # tolerance for rounded proportions
  if (length(over))
    warning(length(over), " sample(s) have proportions summing to more than 1 (e.g. ",
            paste(utils::head(over, 3), collapse = ", "), "); they are kept as given.",
            call. = FALSE)
  if (est) {
    nil <- names(tot)[tot == 0]
    if (length(nil))
      stop(length(nil), " consumer(s) have estimated contributions that are all 0 (e.g. ",
           paste(utils::head(nil, 3), collapse = ", "), "): a diet must sum to 1.",
           call. = FALSE)
    under <- names(tot)[tot < 0.99]
    if (length(under))
      warning(length(under), " consumer(s) have estimated contributions summing to less ",
              "than 0.99 (e.g. ", paste(utils::head(under, 3), collapse = ", "),
              "): a source may be missing from the table. The shares are of the ",
              "sources given.", call. = FALSE)
  }
  invisible(TRUE)
}

# Internal: reads -> per-sample proportions (relative read abundance). The new
# column replaces `weight` in the spec; the raw reads column is kept as
# `weight_raw`. Samples whose reads sum to 0 contribute nothing, with a warning.
.dv_add_rra <- function(data, spec) {
  raw <- spec$weight
  v <- .dv_as_num(data[[raw]])
  sid <- as.character(data[[spec$stomach]])
  tot <- stats::ave(ifelse(is.na(v), 0, v), sid, FUN = sum)
  zero <- unique(sid[tot == 0])
  if (length(zero))
    warning(length(zero), " sample(s) have no reads (e.g. ",
            paste(utils::head(zero, 3), collapse = ", "),
            "); they contribute nothing to the relative read abundance.", call. = FALSE)
  new <- "rra"
  while (new %in% names(data)) new <- paste0(new, "_")
  # a record without a read count stays NA (not measured), not 0
  data[[new]] <- ifelse(tot > 0, v / tot, NA_real_)
  spec$weight_raw <- raw
  spec$weight <- new
  list(data = data, spec = spec)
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

# Internal: take the rows standing for empty stomachs out of the diet table.
# Returns list(data, empty), `empty` being one row per empty stomach (predator,
# stomach and covariate columns) or NULL.
.dv_split_empty <- function(data, spec, empty) {
  pn <- spec$prey_name
  if (is.null(empty)) {
    if (!is.null(pn) && pn %in% names(data)) {
      lab <- tolower(trimws(as.character(data[[pn]])))
      n <- sum(lab %in% c("empty", "empty stomach", "vide", "estomac vide"), na.rm = TRUE)
      if (n)
        warning(n, " record(s) have a prey name that reads 'empty'. They are counted ",
                "as unidentified prey; set `empty = ` in dv_prepare() to treat them ",
                "as empty stomachs.", call. = FALSE)
    }
    return(list(data = data, empty = NULL))
  }
  if (!is.character(empty) || !length(empty))
    stop("`empty` must be the label(s) of an empty stomach or the name of a ",
         "logical column.", call. = FALSE)
  if (length(empty) == 1L && empty %in% names(data)) {
    flag <- data[[empty]]
    if (!is.logical(flag))
      stop("The `empty` column `", empty, "` must be logical (TRUE = empty stomach).",
           call. = FALSE)
    is_empty <- flag %in% TRUE
  } else {
    if (is.null(pn) || !pn %in% names(data))
      stop("`empty` labels are matched against the prey name column; the spec has ",
           "none in `data`. Give a logical column instead.", call. = FALSE)
    lab <- tolower(trimws(as.character(data[[pn]])))
    is_empty <- lab %in% tolower(trimws(empty))
  }
  if (!any(is_empty)) {
    warning("No record matches `empty`; nothing was set aside.", call. = FALSE)
    return(list(data = data, empty = NULL))
  }
  st <- as.character(data[[spec$stomach]])
  mixed <- intersect(unique(st[is_empty]), unique(st[!is_empty]))
  if (length(mixed))
    warning(length(mixed), " stomach(s) have an empty row and prey records (e.g. ",
            paste(utils::head(mixed, 3), collapse = ", "), "); their prey records are ",
            "kept and the empty row is dropped.", call. = FALSE)
  keep_cols <- intersect(c(spec$predator, spec$stomach, spec$covariates), names(data))
  e <- data[is_empty & !st %in% mixed, keep_cols, drop = FALSE]
  e <- e[!duplicated(as.character(e[[spec$stomach]])), , drop = FALSE]
  rownames(e) <- NULL
  d <- data[!is_empty, , drop = FALSE]
  rownames(d) <- NULL
  list(data = d, empty = if (nrow(e)) e else NULL)
}

# Internal: remove non-food records. Returns list(data, log, emptied).
.dv_apply_exclude <- function(data, spec, ranks, exclude) {
  if (!is.character(exclude) || !length(exclude) || anyNA(exclude))
    stop("`exclude` must be a character vector of prey names or taxa.", call. = FALSE)
  ex <- unique(tolower(trimws(exclude)))
  cols <- intersect(c(spec$prey_name, ranks), names(data))
  hit_by <- rep(NA_character_, nrow(data))
  for (cl in cols) {
    v <- tolower(trimws(as.character(data[[cl]])))
    m <- is.na(hit_by) & v %in% ex
    hit_by[m] <- v[m]
  }
  hit <- !is.na(hit_by)
  log <- if (any(hit)) {
    tb <- table(hit_by[hit])
    data.frame(matched = names(tb), n_records = as.integer(tb), stringsAsFactors = FALSE)
  } else data.frame(matched = character(0), n_records = integer(0))
  miss <- setdiff(ex, log$matched)
  if (length(miss))
    warning("`exclude` matched nothing for: ", paste0("'", miss, "'", collapse = ", "),
            call. = FALSE)
  st <- as.character(data[[spec$stomach]])
  gone <- setdiff(unique(st[hit]), unique(st[!hit]))
  emptied <- NULL
  if (length(gone)) {
    keep_cols <- intersect(c(spec$predator, spec$stomach, spec$covariates), names(data))
    emptied <- data[st %in% gone, keep_cols, drop = FALSE]
    emptied <- emptied[!duplicated(as.character(emptied[[spec$stomach]])), , drop = FALSE]
    rownames(emptied) <- NULL
  }
  d <- data[!hit, , drop = FALSE]
  rownames(d) <- NULL
  list(data = d, log = log, emptied = emptied)
}
