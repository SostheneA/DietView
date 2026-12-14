# Internal: the taxon label used to count richness or build categories. With
# `rank = NULL`, the finest resolved (deepest non-NA) label of each record;
# otherwise the label at that rank (case-insensitive, see .dv_match_rank()),
# records unidentified there giving NA. A lineage gap label at that rank
# ("Polychaeta (no order)") is kept as a category.
.dv_taxon_label <- function(data, ranks, rank = NULL) {
  if (is.null(rank))
    return(.dv_disambiguate_taxa(data, ranks, .dv_leaf_label(data, ranks)))
  rank <- .dv_match_rank(rank, ranks)
  v <- as.character(data[[rank]])
  v[v == "" | v == "NA"] <- NA
  .dv_disambiguate_taxa(data, ranks[seq_len(match(rank, ranks))], v)
}

# Internal: the finest resolved (deepest non-NA) rank label for each record.
# Lineage gap labels are skipped: they are never a resolved taxon.
.dv_leaf_label <- function(data, ranks) {
  lab <- rep(NA_character_, nrow(data))
  for (r in ranks) {
    v <- as.character(data[[r]])
    ok <- !is.na(v) & v != "" & !.dv_is_gap(v)
    lab[ok] <- v[ok]          # later (finer) ranks overwrite -> deepest wins
  }
  lab
}

# A taxon label is not a unique taxonomic identifier: identical genus/family
# names can be found below distinct ancestors. Keep short labels where they are
# unambiguous, but qualify true homonyms (lineages that contradict each other,
# not lineages that are only incomplete) when exporting analytical categories.
.dv_taxon_paths <- function(data, ranks) {
  if (!nrow(data)) return(character())
  parts <- lapply(data[, ranks, drop = FALSE], function(x) {
    x <- as.character(x)
    x[is.na(x) | x == ""] <- "<unidentified>"
    .dv_id_part(x)
  })
  do.call(paste, c(parts, sep = " > "))
}

.dv_disambiguate_taxa <- function(data, ranks, labels) {
  if (!length(labels)) return(labels)
  valid <- !is.na(labels) & nzchar(labels) & labels != "NA"
  if (!any(valid)) return(labels)
  path <- .dv_taxon_paths(data, ranks)
  unique_pairs <- unique(data.frame(label = labels[valid], path = path[valid],
                                    stringsAsFactors = FALSE))
  cand <- unique(unique_pairs$label[duplicated(unique_pairs$label)])
  # a label is a homonym only when two of its lineages contradict each other
  # at a rank known in both; a lineage that is only incomplete (an ancestor
  # missing, or a lineage gap) is the same taxon, not a second one
  anc <- lapply(data[, ranks, drop = FALSE], function(x) {
    x <- as.character(x); x[is.na(x) | x == "" | x == "NA" | .dv_is_gap(x)] <- NA; x
  })
  conflict <- vapply(cand, function(l) {
    ix <- which(valid & labels == l)
    any(vapply(anc, function(v) length(unique(stats::na.omit(v[ix]))) > 1L, logical(1)))
  }, logical(1))
  homonyms <- cand[conflict]
  hit <- valid & labels %in% homonyms
  labels[hit] <- paste0(labels[hit], " [", path[hit], "]")
  labels
}

#' Describe the sampled diet dataset
#'
#' A quick overview of sample structure, computed before any figure: how many
#' stomachs and prey records each predator contributes, how many distinct prey
#' taxa were seen, and the mean number of prey records per stomach. Optionally
#' broken down by a covariate.
#'
#' By default (`rank = NULL`) a taxon is the finest resolved label of each
#' record, which mixes ranks: a stomach with *Themisto libellula* and
#' "Amphipoda" counts two taxa although *Themisto* is an amphipod, so `n_taxa`
#' overstates richness, more so as digestion advances. Give `rank` to count
#' taxa at one stated rank instead, unidentified records excluded.
#'
#' @param prep A `dietview_prep` from [dv_prepare()].
#' @param by Optional covariate column to break the summary down by.
#' @param rank Optional rank (one of `prep$ranks`, e.g. `"family"`) at which
#'   `n_taxa` is counted, case-insensitive (`"family"` or `"Family"`). `NULL`
#'   (default) uses the finest resolved label. At a stated rank, a lineage gap
#'   group such as `"Polychaeta (no order)"` counts as one category.
#' @return A data.frame with one row per predator (and per `by` level), with
#'   `n_stomachs`, `n_records`, `n_taxa`, `records_per_stomach`,
#'   `n_individuals` when samples pool several stomachs (`dv_spec(n_pooled = )`),
#'   and, when a
#'   weight column is declared, `total_weight` (the sum of the measured
#'   weights) and `weight_coverage` (the percentage of records with a measured
#'   weight, a count of records, not a share of the biomass); when a count
#'   column is declared, `count_coverage` (the percentage of records with a
#'   count). Shares of weight or number in
#'   DietView are shares of what was measured: a record without a weight
#'   adds nothing to the weight views, so read them together with the
#'   coverage. `n_stomachs` counts the stomachs with prey records. When the
#'   empty stomachs were set aside with `dv_prepare(empty = )`, `n_empty`
#'   counts them and `pct_empty` gives their percentage of all the group's
#'   units. Units that held only items removed by `dv_prepare(exclude = )`
#'   are counted apart in `n_excluded_only`, and (DNA data) samples with no
#'   taxon detected in `n_no_detection`: they are in the denominator of
#'   `pct_empty`, not in `n_empty`. With estimated contributions, record
#'   counts and taxon richness are undefined (`NA`); `n_sources` counts the
#'   sources of the model.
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
#' dv_summary(prep)
#' dv_summary(prep, by = "region")
#' head(dv_summary(prep, rank = "class"))
#' @export
dv_summary <- function(prep, by = NULL, rank = NULL) {
  stopifnot(inherits(prep, "dietview_prep"))
  d <- prep$data
  pred <- prep$spec$predator
  stom <- prep$spec$stomach
  wcol <- prep$spec$weight
  ccol <- prep$spec$count
  if (!is.null(by) && !by %in% names(d))
    stop("`by` column not found: ", by, call. = FALSE)

  leaf <- .dv_taxon_label(d, prep$ranks, rank)
  gcols <- c(pred, if (!is.null(by)) by)
  gkey <- do.call(paste, c(d[gcols], sep = "\r"))

  split_idx <- split(seq_len(nrow(d)), gkey)
  rows <- lapply(split_idx, function(ix) {
    g <- d[ix[1], gcols, drop = FALSE]
    out <- data.frame(g, check.names = FALSE, row.names = NULL)
    out$n_stomachs <- length(unique(as.character(d[[stom]])[ix]))
    out$n_records  <- length(ix)
    out$n_taxa     <- length(unique(stats::na.omit(leaf[ix])))
    out$records_per_stomach <- round(out$n_records / out$n_stomachs, 2)
    if (!is.null(prep$spec$n_pooled) && prep$spec$n_pooled %in% names(d)) {
      ps <- .dv_pool_sizes(d[ix, , drop = FALSE], prep$spec)
      out$n_individuals <- as.integer(sum(ps))
    }
    if (!is.null(wcol) && wcol %in% names(d)) {
      wv <- .dv_as_num(d[[wcol]][ix])
      out$total_weight <- sum(wv, na.rm = TRUE)
      out$weight_coverage <- round(100 * mean(!is.na(wv)), 1)
    }
    if (!is.null(ccol) && ccol %in% names(d))
      out$count_coverage <- round(100 * mean(!is.na(.dv_as_num(d[[ccol]][ix]))), 1)
    # estimated contributions: rows are sources of a model, not prey records
    if (.dv_is_estimated(prep)) {
      out$n_sources <- out$n_taxa
      out$n_records <- out$n_taxa <- out$records_per_stomach <- NA_real_
    }
    out
  })
  if (!length(rows)) {
    res <- data.frame(d[0, gcols, drop = FALSE], n_stomachs = integer(0),
                      n_records = integer(0), n_taxa = integer(0),
                      records_per_stomach = numeric(0), check.names = FALSE)
    if (!is.null(wcol) && wcol %in% names(d)) {
      res$total_weight <- numeric(0); res$weight_coverage <- numeric(0)
    }
    if (!is.null(ccol) && ccol %in% names(d)) res$count_coverage <- numeric(0)
    return(.dv_add_empty(res, prep, gcols))     # data made of empty stomachs only
  }
  res <- do.call(rbind, rows)
  res <- .dv_add_empty(res, prep, gcols)
  res <- res[order(-res$n_stomachs), , drop = FALSE]
  rownames(res) <- NULL
  res
}

# Internal: add n_empty and pct_empty (share of all stomachs that were empty)
# to a dv_summary() table, from prep$empty. A group made of empty stomachs only
# gets a row with n_stomachs = 0.
.dv_add_empty <- function(res, prep, gcols) {
  e <- prep$empty
  if (is.null(e) || !nrow(e)) return(res)
  if (!all(gcols %in% names(e))) return(res)
  key_r <- do.call(paste, c(res[gcols], sep = "\r"))
  key_e <- do.call(paste, c(e[gcols], sep = "\r"))
  # why a unit holds no food: empty when examined, emptied by `exclude`, or
  # (DNA) no taxon detected. Only the first is an observed empty stomach.
  reason <- if ("reason" %in% names(e)) e$reason else rep("empty", nrow(e))
  extra <- setdiff(unique(key_e), key_r)
  if (length(extra)) {
    add <- e[match(extra, key_e), gcols, drop = FALSE]
    fill <- res[rep(NA_integer_, length(extra)), setdiff(names(res), gcols), drop = FALSE]
    fill$n_stomachs <- 0L; fill$n_records <- 0L; fill$n_taxa <- 0L
    res <- rbind(res, cbind(add, fill))
    key_r <- c(key_r, extra)
  }
  count <- function(rs) { v <- as.integer(table(key_e[reason == rs])[key_r]); v[is.na(v)] <- 0L; v }
  res$n_empty <- count("empty")
  if (any(reason == "only excluded items")) res$n_excluded_only <- count("only excluded items")
  if (any(reason == "no detection")) res$n_no_detection <- count("no detection")
  all_units <- res$n_stomachs + res$n_empty + (res$n_excluded_only %||% 0L) +
    (res$n_no_detection %||% 0L)
  res$pct_empty <- round(100 * res$n_empty / all_units, 1)
  res
}

#' Build a sampling-unit by prey-category matrix
#'
#' Reshapes the records into a unit x category matrix - the standard input to
#' multivariate diet analysis (ordination, PERMANOVA, compositional regression).
#' Rows are the sampling unit (stomachs by default, or any coarser unit such as
#' a trawl set), columns are prey categories, and cells carry the chosen
#' currency. DietView does not run those analyses; this is the handoff to the
#' tools that do.
#'
#' @param prep A `dietview_prep` from [dv_prepare()].
#' @param category Column giving the prey category. Defaults to `prey_category`
#'   (from [dv_aggregate_rare_prey()]) if present, otherwise the finest resolved
#'   rank label. Homonymous taxon labels are automatically qualified with their
#'   lineage. Set `category = "prey_category_id"` after threshold aggregation
#'   for a stable fully qualified category identifier across datasets.
#'   Ignored when `rank` is given.
#' @param unit Column giving the sampling unit. Defaults to the spec's stomach.
#' @param rank Optional rank (one of `prep$ranks`, e.g. `"class"`;
#'   case-insensitive): columns are
#'   then the taxa at that rank, plus the unidentified column (`"NA"`) when
#'   `include_na = TRUE`.
#' @param currency `"weight"` (summed mass, or the quantity of
#'   `weight_type`), `"occurrence"` (record counts), or `"fo"`
#'   (presence/absence, one per unit). With `weight_type = "estimated"`, only
#'   `"weight"` is allowed.
#' @param include_na Keep an explicit unidentified column.
#' @return A numeric matrix with `unit` row names and category column names.
#'   With `currency = "weight"`, cells are sums of the measured weights (a
#'   record without a weight adds nothing), and the attribute
#'   `"weight_coverage"` gives, for each row, the percentage of its records
#'   that have a measured weight.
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
#' # Atlantic cod only, for speed
#' cod <- dat[dat$predator_common == "Atlantic cod", ]
#' prep_cod <- dv_prepare(cod, spec, taxonomy = "table", lineage = ices_lineage,
#'                        verbose = FALSE)
#' m <- dv_diet_matrix(prep_cod, currency = "occurrence")
#' dim(m)
#' m_class <- dv_diet_matrix(prep_cod, rank = "class", currency = "weight")
#' m_class[1:5, 1:4]
#' # vegan::decostand(m, "total"); vegan::vegdist(m, "bray")
#' @export
dv_diet_matrix <- function(prep, category = NULL, unit = NULL, rank = NULL,
                      currency = c("weight", "occurrence", "fo"),
                      include_na = TRUE) {
  stopifnot(inherits(prep, "dietview_prep"))
  currency <- match.arg(currency)
  if (currency != "weight")
    .dv_refuse_estimated(prep, paste0("dv_diet_matrix(currency = '", currency, "')"))
  d <- prep$data
  if (is.null(unit)) unit <- prep$spec$stomach
  if (!unit %in% names(d)) stop("`unit` column not found: ", unit, call. = FALSE)

  if (!is.null(rank)) {
    cat_vec <- .dv_taxon_label(d, prep$ranks, rank)
  } else {
    if (is.null(category)) {
      category <- if ("prey_category" %in% names(d)) "prey_category" else NULL
    }
    if (!is.null(category) && !category %in% names(d))
      stop("`category` column not found: ", category, call. = FALSE)
    cat_vec <- if (is.null(category)) .dv_taxon_label(d, prep$ranks)
               else as.character(d[[category]])
    if (identical(category, "prey_category"))
      cat_vec <- .dv_disambiguate_taxa(d, prep$ranks, cat_vec)
  }
  if (include_na) cat_vec[is.na(cat_vec) | cat_vec == ""] <- "NA"

  u <- as.character(d[[unit]])
  keep <- !is.na(cat_vec) & !is.na(u)
  u <- u[keep]; cat_vec <- cat_vec[keep]

  val <- switch(currency,
    weight = {
      w <- prep$spec$weight
      if (is.null(w) || !w %in% names(d))
        stop("currency = 'weight' needs a weight column in the spec.",
             call. = FALSE)
      .dv_as_num(d[[w]])[keep]
    },
    occurrence = rep(1, length(u)),
    fo = rep(1, length(u))
  )
  measured <- !is.na(val)
  val[is.na(val)] <- 0

  if (!length(u)) {
    m <- matrix(0, nrow = 0L, ncol = 0L,
                dimnames = list(character(), character()))
  } else {
    m <- tapply(val, list(u, cat_vec), sum)
    m[is.na(m)] <- 0
    if (currency == "fo") m[m > 0] <- 1
    storage.mode(m) <- "double"
    if (currency == "weight")
      attr(m, "weight_coverage") <-
        stats::setNames(round(100 * as.numeric(tapply(measured, u, mean)[rownames(m)]), 1),
                        rownames(m))
  }
  m
}
