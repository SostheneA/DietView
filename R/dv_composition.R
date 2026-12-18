# Lot B: diet composition, diversity and sample adequacy -----------------------

# Internal: the groups of a metric (the predator, then `by`), checked.
.dv_metric_groups <- function(prep, by) {
  stopifnot(inherits(prep, "dietview_prep"))
  g <- c(prep$spec$predator, by)
  miss <- setdiff(g, names(prep$data))
  if (length(miss)) stop("Column(s) not in the data: ", paste(miss, collapse = ", "),
                         call. = FALSE)
  unique(g)
}

# Internal: record-level pieces shared by the metrics (group key, taxon label
# at `rank`, stomach id, counts and weights), on the records that have a group.
.dv_records <- function(prep, rank, groups, include_na) {
  d <- prep$data
  rank <- .dv_match_rank(rank, prep$ranks)
  # Group keys are decoded by splitting on a carriage return.
  fields <- unname(lapply(groups, function(g) as.character(d[[g]])))
  for (i in seq_along(fields)) {
    if (any(grepl("\r", fields[[i]], fixed = TRUE))) {
      stop("Carriage return in grouping column: ", groups[i], call. = FALSE)
    }
  }
  key <- do.call(paste, c(fields, sep = "\r"))
  ok <- rep(TRUE, nrow(d))
  for (g in groups) ok <- ok & !is.na(d[[g]]) & as.character(d[[g]]) != ""
  lab <- .dv_taxon_label(d, prep$ranks, rank)
  if (isTRUE(include_na)) lab[is.na(lab) | lab == ""] <- "NA"
  wcol <- prep$spec$weight; ccol <- prep$spec$count
  list(key = key[ok], lab = lab[ok], sid = as.character(d[[prep$spec$stomach]])[ok],
       w = if (!is.null(wcol) && wcol %in% names(d)) .dv_as_num(d[[wcol]])[ok] else NULL,
       n = if (!is.null(ccol) && ccol %in% names(d)) .dv_as_num(d[[ccol]])[ok] else NULL,
       rank = rank, groups = groups, gvals = d[ok, groups, drop = FALSE])
}

# Internal: split "a\rb" keys back into group columns.
.dv_key_cols <- function(keys, groups) {
  parts <- strsplit(keys, "\r", fixed = TRUE)
  out <- as.data.frame(lapply(seq_along(groups), function(i)
    vapply(parts, function(p) if (length(p) >= i) p[i] else NA_character_, character(1))),
    stringsAsFactors = FALSE, col.names = paste0("g", seq_along(groups)))
  names(out) <- groups   # keep names such as "Fish species" as they are
  out
}

# Internal: fast aggregation for the metrics and their bootstrap. `d` holds
# the precomputed columns .key (group), .lab (taxon at rank, NA if not
# identified), the stomach column, and .n / .w (counts, weights; NULL if
# absent). Returns one row per group x taxon with the stomachs, records,
# counts, weights, the group totals and the summed within-stomach shares used
# by %PSIRI.
#
# Units are local to their group: a stomach whose records fall in two groups
# (a covariate that varies within it) counts once in each group's total.
# Missing values are not zeros: the count or weight of a group x taxon is the
# sum of its measured records, and NA when none of them was measured.
# %PSIRI uses, in each stomach, the measures known for every identified prey
# of that stomach (count, weight, or the mean of both); a stomach where no
# measure is complete adds nothing (`psiri_skipped` counts them per group).
.dv_agg <- function(d, stomach, has_n, has_w) {
  key <- d$.key; lab <- d$.lab
  gl <- unique(key); g <- match(key, gl); G <- length(gl)
  gs <- paste(key, as.character(d[[stomach]]), sep = "\r\r")
  s <- match(gs, unique(gs))
  first_s <- !duplicated(s)
  n_total <- tabulate(g[first_s], G)
  id <- !is.na(lab)
  if (!any(id)) return(NULL)
  tl <- unique(lab[id]); t <- match(lab, tl); Tn <- length(tl)
  cell <- (g - 1L) * Tn + t                       # NA where not identified
  ci <- cell[id]; si <- s[id]
  cells <- sort(unique(ci))
  pos <- match(ci, cells)
  pair <- as.numeric(ci) * (max(si) + 1) + si     # one number per cell x stomach
  n_with <- tabulate(pos[!duplicated(pair)], length(cells))
  n_rec <- tabulate(pos, length(cells))
  sumv <- function(v) {
    vi <- v[id]; k <- !is.na(vi)
    tot <- as.numeric(rowsum(ifelse(k, vi, 0), pos, reorder = TRUE))
    tot[tabulate(pos[k], length(cells)) == 0L] <- NA_real_
    tot
  }
  num <- if (has_n) sumv(d$.n) else rep(NA_real_, length(cells))
  wt  <- if (has_w) sumv(d$.w) else rep(NA_real_, length(cells))
  gi <- (cells - 1L) %/% Tn + 1L; ti <- (cells - 1L) %% Tn + 1L
  # within-stomach shares among the identified prey, for %PSIRI
  ab <- list()
  if (has_n) ab$n <- d$.n[id]
  if (has_w) ab$w <- d$.w[id]
  if (length(ab)) {
    shares <- lapply(ab, function(a) {
      known <- !is.na(a); a0 <- ifelse(known, a, 0)
      tot <- rowsum(a0, si, reorder = FALSE)
      all_known <- rowsum(as.numeric(!known), si, reorder = FALSE) == 0
      ix <- match(si, as.integer(rownames(tot)))
      tt <- as.numeric(tot[ix]); ok <- as.logical(all_known[ix]) & tt > 0
      ifelse(ok, a0 / tt, NA_real_)
    })
    M <- do.call(cbind, shares)
    share <- rowMeans(M, na.rm = TRUE); share[is.nan(share)] <- NA_real_
    psh <- as.numeric(rowsum(ifelse(is.na(share), 0, share), pos, reorder = TRUE))
    # stomachs with identified prey but no complete measure
    u_bad <- tapply(is.na(share), si, all)
    u_grp <- g[id][match(as.integer(names(u_bad)), si)]
    skipped <- tabulate(u_grp[u_bad], G)
    usable <- tabulate(u_grp[!u_bad], G)
  } else {
    psh <- rep(NA_real_, length(cells)); skipped <- integer(G); usable <- integer(G)
  }
  # identification coverage of each group (records)
  cov <- tabulate(g[id], G) / tabulate(g, G)
  data.frame(.key = gl[gi], taxon = tl[ti], n_stomachs = n_with, n_records = n_rec,
             number = num, weight = wt, n_total = n_total[gi], psiri_sum = psh,
             psiri_skipped = skipped[gi], psiri_usable = usable[gi],
             coverage = round(100 * cov[gi], 1), stringsAsFactors = FALSE)
}

# Internal: add the precomputed columns used by .dv_agg() to the data.
.dv_with_keys <- function(prep, rank, groups, include_na, extra = NULL) {
  r <- .dv_records(prep, rank, groups, include_na)
  d <- prep$data
  ok <- rep(TRUE, nrow(d))
  for (g in groups) ok <- ok & !is.na(d[[g]]) & as.character(d[[g]]) != ""
  miss <- setdiff(extra, names(d))
  if (length(miss)) stop("Column(s) not in the data: ", paste(miss, collapse = ", "),
                         call. = FALSE)
  keep <- unique(c(groups, prep$spec$stomach, prep$spec$n_pooled, extra,
                   intersect(names(d), c(prep$spec$covariates))))
  if (!any(ok))
    stop("No record has a value in ", paste0("`", groups, "`", collapse = " and "),
         ": every record has NA or an empty value there.", call. = FALSE)
  d <- d[ok, keep, drop = FALSE]
  d$.key <- r$key; d$.lab <- r$lab
  d$.n <- if (!is.null(r$n)) r$n else NULL
  d$.w <- if (!is.null(r$w)) r$w else NULL
  if (length(groups) > 1L) {
    st <- as.character(d[[prep$spec$stomach]])
    first <- !duplicated(st)
    k1 <- stats::setNames(d$.key[first], st[first])
    split_st <- unique(st[d$.key != k1[st]])
    if (length(split_st))
      warning(length(split_st), " ", .dv_unit(prep$spec, if (length(split_st) == 1) 1L else 2L),
              " fall in more than one group (e.g. ", paste(utils::head(split_st, 3), collapse = ", "),
              "): a grouping column varies within a ", .dv_unit(prep$spec, 1L),
              ". They are counted in each group, and the bootstrap will refuse them.",
              call. = FALSE)
  }
  d
}

# Internal: composition table from .dv_agg() output.
.dv_composition_from_agg <- function(a, groups, has_n, has_w) {
  if (is.null(a) || !nrow(a)) return(NULL)
  # shares of the measured material: a taxon never measured stays NA
  pct <- function(v) {
    tot <- stats::ave(v, a$.key, FUN = function(z) sum(z, na.rm = TRUE))
    ifelse(!is.na(v) & tot > 0, 100 * v / tot, NA_real_)
  }
  a$pct_fo <- 100 * a$n_stomachs / a$n_total
  a$pct_records <- pct(a$n_records)
  if (has_n) a$pct_number <- pct(a$number)
  if (has_w) a$pct_weight <- pct(a$weight)
  # %PSIRI (Brown et al. 2012) needs counts or weights; with records only it
  # would be another index, so it is not given
  if (has_n || has_w)
    a$pct_psiri <- ifelse(a$psiri_usable > 0, 100 * a$psiri_sum / a$n_total, NA_real_)
  if (has_n && has_w) {
    a$iri <- (a$pct_number + a$pct_weight) * a$pct_fo
    a$pct_iri <- pct(a$iri)
  }
  metrics <- c("pct_fo", if (has_n) "pct_number", if (has_w) "pct_weight",
               "pct_records", if (has_n && has_w) c("iri", "pct_iri"),
               if (has_n || has_w) "pct_psiri")
  long <- data.frame(.key = rep(a$.key, length(metrics)), prey = rep(a$taxon, length(metrics)),
                     metric = rep(metrics, each = nrow(a)),
                     estimate = unlist(lapply(metrics, function(m) a[[m]]), use.names = FALSE),
                     n_stomachs = rep(a$n_total, length(metrics)),
                     n_with_prey = rep(a$n_stomachs, length(metrics)),
                     coverage = rep(a$coverage, length(metrics)), stringsAsFactors = FALSE)
  long
}

# Internal: replace the .key column by the group columns.
.dv_expand_key <- function(x, groups) {
  if (is.null(x) || !nrow(x)) return(x)
  cbind(.dv_key_cols(x$.key, groups), x[setdiff(names(x), ".key")])
}

#' Diet composition: %FO, %N, %W, IRI and %PSIRI in one table
#'
#' The standard composition indices of a diet, for each predator (and each
#' level of `by`) and each prey taxon at `rank`, in one long table:
#' \describe{
#'   \item{`pct_fo`}{frequency of occurrence: the percentage of the group's
#'     stomachs (with food) that hold the prey.}
#'   \item{`pct_number`, `pct_weight`, `pct_records`}{the prey's share of the
#'     counts, weights or records of the group identified at `rank` (pooled
#'     over stomachs). `pct_number` needs `count` in the spec, `pct_weight`
#'     needs `weight`.}
#'   \item{`iri`, `pct_iri`}{index of relative importance (Pinkas et al. 1971),
#'     `(%N + %W) x %FO`, and its percentage of the group total; only when the
#'     spec has both counts and weights.}
#'   \item{`pct_psiri`}{prey-specific index of relative importance (Brown et
#'     al. 2012): the mean, over the group's stomachs, of the prey's share
#'     within each stomach, `(%N_ij + %W_ij) / 2`, among the stomach's prey
#'     identified at `rank`. With only counts or only weights the available
#'     share is used; with neither, it is not given. Its sum over prey is
#'     the percentage of stomachs with at least one prey identified at
#'     `rank` (100 with `include_na = TRUE`) when every prey is measured.}
#' }
#'
#' With molecular data (`dv_spec(weight_type = "reads"`, `"rra"` or
#' `"proportion")`), the `weight` column holds reads, relative read abundance
#' or proportions, not prey mass: the share is reported as `pct_reads`
#' (pooled share of reads), `pct_rra` (mean RRA over samples) or
#' `pct_proportion`, never as `pct_weight`, and IRI, %IRI and %PSIRI, which
#' are built on %W, are left out. With `weight_type = "volume"`, the share
#' is %V (`pct_volume`) and IRI is the volumetric IRI of Pinkas et al.
#' (1971). With `weight_type = "estimated"` (mixing-model contributions), only
#' `pct_estimated` (and %N if counts are given) is reported: %FO, %records,
#' IRI and %PSIRI rest on prey presence, which a mixing model does not give.
#'
#' %N, %W and %records are shares of the prey identified at `rank`, as in the
#' rest of DietView: they add up to 100. A missing count or weight is "not
#' measured", not 0: %N and %W are shares of the measured records, a prey
#' never counted (or weighed) in a group gets `NA`, and the provenance and a
#' warning say how many records were not measured. %PSIRI (Brown et al.
#' 2012) needs counts or weights: it is not given when the spec has neither.
#' Within a stomach it uses the measures known for every identified prey of
#' that stomach (both, or the one that is complete); a stomach where neither
#' is complete adds nothing to it. If nothing is identified at `rank` in the
#' groups asked for, the function stops with a message. %FO is over all the group's stomachs
#' with food, including those whose prey are not identified at `rank`;
#' `coverage` gives the percentage of the group's records identified at
#' `rank`. With `include_na = TRUE` the unidentified records become one prey
#' called `"NA"`. Empty stomachs set aside with `dv_prepare(empty = )` are not
#' counted. When one row of the stomach column is a pooled sample
#' (`dv_spec(n_pooled = )`), %FO is the share of samples, not of fish.
#'
#' @param prep A `dietview_prep` from [dv_prepare()].
#' @param rank Taxonomic rank of the prey (default `"family"`).
#' @param by Optional column(s) to split each predator by (area, year, size
#'   class...).
#' @param include_na Keep the records not identified at `rank` as a prey
#'   called `"NA"` (default `FALSE`).
#' @param min_stomachs Groups with fewer stomachs are dropped (default 1).
#' @param ci Add bootstrap percentile intervals `lo`, `hi` (default `FALSE`).
#'   Stomachs are resampled within each group, or the units of `boot_unit`.
#' @param n_boot,conf,seed Number of bootstrap replicates (default 999),
#'   interval level (0.95) and seed (none). The seed does not change the
#'   random stream of the session.
#' @param boot_unit Optional column of a coarser unit to resample instead of
#'   stomachs (a set or haul), for a cluster bootstrap when stomachs of one set
#'   are not independent.
#' @param by_stage If `TRUE`, each prey taxon is split by its life stage
#'   (`dv_spec(prey_stage = )`): "Clupeidae (larva)", "Clupeidae (adult)".
#'   Records with no stage are labelled "stage unknown". The denominators are
#'   unchanged.
#' @return A [dv_result]: the group columns, `prey`, `metric`, `estimate`
#'   (in %, or the raw IRI), `lo`, `hi` with `ci = TRUE`, `n_stomachs` (the
#'   group's stomachs), `n_with_prey` (the stomachs holding the prey; `NA`
#'   for estimated contributions, which are not observed presences) and
#'   `coverage` (the percentage of the group's records identified at
#'   `rank`).
#' @references
#' Pinkas L., Oliphant M.S. & Iverson I.L.K. (1971) Food habits of albacore,
#'   bluefin tuna and bonito in California waters. California Department of
#'   Fish and Game, Fish Bulletin 152.
#'
#' Brown S.C., Bizzarro J.J., Cailliet G.M. & Ebert D.A. (2012) Breaking with
#'   tradition: redefining measures for diet description with a case study of
#'   the Aleutian skate. Environmental Biology of Fishes 95: 3-20.
#' @seealso [dv_diversity()], [dv_accumulation()], [dv_rank_table()] for the
#'   hierarchical view.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake"), ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count",
#'                 covariates = c("period", "size_class"))
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' comp <- dv_composition(prep, rank = "family")
#' comp[comp$metric == "pct_psiri" & comp$estimate > 10, ]
#' # with intervals, by period (resampling stomachs)
#' \donttest{
#' # Small demonstration only. Use more replicates for inference.
#' ci <- dv_composition(prep, rank = "class", by = "period", ci = TRUE,
#'                      n_boot = 19, seed = 1)
#' ci[ci$metric == "pct_fo", ]
#' }
#' @export
dv_composition <- function(prep, rank = "family", by = NULL, include_na = FALSE,
                           min_stomachs = 1, ci = FALSE, n_boot = 999, conf = 0.95,
                           seed = NULL, boot_unit = NULL, by_stage = FALSE) {
  groups <- .dv_metric_groups(prep, by)
  rank <- .dv_match_rank(rank, prep$ranks)
  d0 <- .dv_with_keys(prep, rank, groups, include_na, extra = boot_unit)
  if (isTRUE(by_stage)) {
    sc <- prep$spec$prey_stage
    if (is.null(sc) || !sc %in% names(prep$data))
      stop("by_stage = TRUE needs `prey_stage` in the spec.", call. = FALSE)
    stg <- as.character(.dv_rows_like(prep, groups)[[sc]])
    stg[is.na(stg) | trimws(stg) == ""] <- "stage unknown"
    d0$.lab <- ifelse(is.na(d0$.lab), NA_character_, paste0(d0$.lab, " (", stg, ")"))
  }
  has_n <- !is.null(d0$.n); has_w <- !is.null(d0$.w)
  core <- function(d) .dv_composition_from_agg(.dv_agg(d, prep$spec$stomach, has_n, has_w),
                                               groups, has_n, has_w)
  est <- if (isTRUE(ci))
    .dv_boot(d0, core, prep$spec$stomach, groups, n_boot, conf, seed, boot_unit,
             keys = c(".key", "prey", "metric"), fill = 0)
  else core(d0)
  .dv_need_rows(est, rank, include_na)
  wtype <- prep$spec$weight_type %||% "mass"
  if (has_w && wtype %in% c("reads", "rra", "proportion")) {
    # reads, RRA or proportions are not prey mass: name the share for what it
    # is, and leave out the indices built on %W
    est <- est[!est$metric %in% c("iri", "pct_iri", "pct_psiri"), , drop = FALSE]
    est$metric[est$metric == "pct_weight"] <- paste0("pct_", wtype)
  } else if (has_w && wtype == "volume") {
    est$metric[est$metric == "pct_weight"] <- "pct_volume"   # IRI on %V (Pinkas 1971)
  } else if (wtype == "estimated") {
    # contributions estimated by a mixing model: presence is an artefact of
    # the fit, so nothing built on presence is shown
    est <- est[est$metric == "pct_weight", , drop = FALSE]
    est$metric[est$metric == "pct_weight"] <- "pct_estimated"
    est$n_with_prey <- NA_integer_     # presence is not observed
  }
  notes <- if (wtype == "estimated") NULL
           else .dv_measure_notes(d0, .dv_agg(d0, prep$spec$stomach, has_n, has_w),
                                  has_n, has_w, wtype, prep$spec)
  est <- .dv_expand_key(est, groups)
  est <- est[est$n_stomachs >= min_stomachs, , drop = FALSE]
  est <- est[order(do.call(paste, c(est[groups], sep = "\r")), est$metric, -est$estimate), ,
             drop = FALSE]
  .dv_result(est, method = switch(wtype,
                           mass = "Diet composition (%FO, %N, %W, IRI, %PSIRI)",
                           volume = "Diet composition (%FO, %N, %V, IRI, %PSIRI)",
                           estimated = "Shares of diet contributions estimated upstream (not observed prey)",
                           paste0("Diet composition (%FO, %", wtype, ", %records)")),
             reference = if (wtype == "estimated") "contributions from a mixing model run outside DietView"
                         else "Pinkas et al. 1971; Brown et al. 2012",
             denominator = if (wtype == "estimated")
                             "share of the summed contributions of each group, sources identified at rank"
                           else paste0("%FO: ", .dv_unit(prep$spec, 2L), " with food in each group; ",
                                       "other shares: prey identified at rank"),
             rank = rank, currency = if (wtype == "mass") "all" else .dv_currency_label(prep, "weight"),
             filters = c(if (!isTRUE(include_na)) "records not identified at rank left out of the shares",
                         if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs"),
                         notes),
             ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                          100 * conf, n_boot, boot_unit %||% .dv_unit(prep$spec, 1L)),
             seed = seed)
}

# Internal: a metric with nothing identified at `rank` has nothing to report.
.dv_need_rows <- function(est, rank, include_na) {
  if (is.null(est) || !nrow(est))
    stop("No record is identified at rank '", rank, "' in the groups asked for: there is ",
         "nothing to compute. Use a coarser rank", if (!isTRUE(include_na))
           ", or include_na = TRUE to keep the unidentified material as one prey", ".",
         call. = FALSE)
  invisible(TRUE)
}

# Internal: how complete the counts and weights are among the identified
# records. Missing values are not zeros: shares are of the measured material,
# and a prey never measured in a group has NA. Returns the provenance notes,
# with a warning when something is missing.
.dv_measure_notes <- function(d, a, has_n, has_w, wtype, spec) {
  if (is.null(a)) return(NULL)
  id <- !is.na(d$.lab); out <- NULL; msg <- NULL
  wname <- switch(wtype, mass = "weight", volume = "volume", reads = "read count",
                  rra = "read count", proportion = "proportion", "weight")
  for (m in c(if (has_n) "n", if (has_w) "w")) {
    v <- d[[paste0(".", m)]][id]
    miss <- sum(is.na(v))
    if (!miss) next
    what <- if (m == "n") "count" else wname
    col <- if (m == "n") "number" else "weight"
    never <- sum(is.na(a[[col]]))
    out <- c(out, sprintf("%s missing on %d of %d identified records (%.1f%%): shares are of the measured records%s",
                          what, miss, length(v), 100 * miss / length(v),
                          if (never) sprintf("; %d group x prey never measured are NA", never) else ""))
    msg <- c(msg, sprintf("%d identified record(s) have no %s: the %s shares are shares of the measured records%s",
                          miss, what, what,
                          if (never) sprintf(", and %d prey never measured in a group get NA", never) else ""))
  }
  if ((has_n || has_w) && !wtype %in% c("reads", "rra", "proportion")) {
    sk <- sum(tapply(a$psiri_skipped, a$.key, `[`, 1))
    if (sk) {
      out <- c(out, sprintf("%d %s without a complete count or weight add nothing to %%PSIRI",
                            sk, .dv_unit(spec, if (sk == 1) 1L else 2L)))
      one <- sk == 1
      msg <- c(msg, sprintf("%d %s %s no complete, non-zero count or weight over %s identified prey: %s nothing to %%PSIRI",
                            sk, .dv_unit(spec, if (one) 1L else 2L), if (one) "has" else "have",
                            if (one) "its" else "their", if (one) "it adds" else "they add"))
    }
  }
  if (length(msg)) warning(paste(msg, collapse = "; "), ".", call. = FALSE)
  out
}

# Internal: the rows of prep$data kept by .dv_with_keys() (records with a
# value in every group column), in the same order.
.dv_rows_like <- function(prep, groups) {
  d <- prep$data
  ok <- rep(TRUE, nrow(d))
  for (g in groups) ok <- ok & !is.na(d[[g]]) & as.character(d[[g]]) != ""
  d[ok, , drop = FALSE]
}

# Internal: the prey share vector of each group for one currency.
.dv_share_vectors <- function(prep, rank, groups, include_na, currency) {
  tb <- .dv_pp_shares(.dv_pp_table(prep, rank, groups, include_na))
  col <- switch(currency, weight = "pct_weight", number = "pct_number",
                records = "pct_records", fo = "pct_fo")
  v <- tb[[col]]
  out <- split(stats::setNames(v, tb$taxon), tb$.key)
  attr(out, "n_total") <- tapply(tb$n_total, tb$.key, `[`, 1)
  out
}

.dv_pick_currency <- function(prep, currency) {
  has_w <- !is.null(prep$spec$weight) && prep$spec$weight %in% names(prep$data)
  has_n <- !is.null(prep$spec$count) && prep$spec$count %in% names(prep$data)
  if (is.null(currency)) return(if (has_w) "weight" else if (has_n) "number" else "records")
  currency <- match.arg(currency, c("weight", "number", "records", "fo"))
  if (currency %in% c("records", "fo", "number") && identical(prep$spec$weight_type, "estimated"))
    stop("currency = '", currency, "' needs prey observed in guts (records, counts or ",
         "presence); with weight_type = 'estimated' use 'weight' (the estimated ",
         "contributions).", call. = FALSE)
  if (currency == "weight" && !has_w) stop("currency = 'weight' needs `weight` in the spec.",
                                           call. = FALSE)
  if (currency == "number" && !has_n) stop("currency = 'number' needs `count` in the spec.",
                                           call. = FALSE)
  currency
}

# Internal: the name of a currency for provenance: "weight" is prey mass only
# when weight_type is "mass"; otherwise it is reads, RRA or proportions.
.dv_currency_label <- function(prep, currency) {
  wt <- prep$spec$weight_type %||% "mass"
  if (identical(currency, "weight") && wt != "mass")
    switch(wt, reads = "reads (pooled share, not mass)", rra = "RRA (relative read abundance, not mass)",
           proportion = "proportions given by the user (not mass)", volume = "volume",
           estimated = "contributions estimated upstream (not observed prey)")
  else currency
}

# Internal: results built on presence mean nothing for contributions
# estimated by a mixing model: every source gets a value above 0 (down to
# 1e-11), so presence would depend on an arbitrary threshold.
.dv_is_estimated <- function(prep) identical(prep$spec$weight_type, "estimated")
.dv_refuse_estimated <- function(prep, what) {
  if (.dv_is_estimated(prep))
    stop(what, " needs prey observed in guts. With weight_type = 'estimated', every source ",
         "gets a contribution above 0 (down to 1e-11 in QFASA; posterior means always above 0 in MixSIAR): whether ",
         "a source is 'present' would depend on an arbitrary threshold, not on an observation.",
         call. = FALSE)
  invisible(TRUE)
}

# Internal: diversity of one share vector (shares in any unit; rescaled here).
.dv_div_indices <- function(x) {
  x <- x[!is.na(x) & x > 0]
  S <- length(x)
  if (!S) return(c(richness = 0, shannon = NA, simpson = NA,
                   hill_1 = NA, hill_2 = NA, pielou = NA, levins_std = NA))
  p <- x / sum(x)
  H <- -sum(p * log(p)); D <- sum(p^2)
  c(richness = S, shannon = H, simpson = 1 - D,
    hill_1 = exp(H), hill_2 = 1 / D,
    pielou = if (S > 1) H / log(S) else NA_real_,
    levins_std = if (S > 1) (1 / D - 1) / (S - 1) else NA_real_)
}

#' Diet diversity and niche breadth
#'
#' Diversity of the diet of each predator (and each level of `by`), from the
#' prey shares at `rank` in one currency: richness, Shannon entropy, Simpson
#' index (1 - sum p^2), Hill numbers of order 1 and 2, Pielou evenness, and
#' the standardised Levins niche breadth (Hurlbert 1978).
#'
#' Levins' niche breadth B = 1 / sum p^2 is the inverse Simpson index and the
#' Hill number of order 2 (Hill 1973): it is given once, as `hill_2`. Its
#' standardised form, `levins_std` = `(B - 1) / (S - 1)`, runs from 0 (one
#' prey) to 1 (all prey equal).
#'
#' The shares are pooled over the group's stomachs, so the indices describe
#' the diet of the group, not of an average individual. Richness grows with
#' the number of stomachs: compare groups of similar size, or use
#' [dv_accumulation()] to see whether richness has levelled off. With
#' `ci = TRUE`, richness gets no interval: a bootstrap sample misses the rare
#' prey, so its interval would sit below the observed richness; Chao2 in
#' [dv_accumulation()] is the estimate to use. The other indices computed
#' from pooled shares are biased low in small samples (in simulations,
#' Hill numbers were about 5% low with 50 stomachs and 1-2% low with 200),
#' so compare groups of similar size. Records not
#' identified at `rank` are left out (or kept as one prey called `"NA"` with
#' `include_na = TRUE`).
#'
#' @inheritParams dv_composition
#' @param currency Share used: `"weight"`, `"number"`, `"records"`, or `"fo"`
#'   (the %FO values rescaled to sum to 1). Default: weight if the spec has
#'   it, otherwise counts, otherwise records.
#' @return A [dv_result]: the group columns, `metric` (`richness`, `shannon`,
#'   `simpson`, `hill_1`, `hill_2` (= inverse Simpson = Levins' B),
#'   `pielou`, `levins_std`), `estimate`, `lo`, `hi` with `ci = TRUE`, `n_stomachs` and
#'   `coverage`.
#' @references
#' Hill M.O. (1973) Diversity and evenness: a unifying notation and its
#'   consequences. Ecology 54: 427-432.
#'
#' Levins R. (1968) Evolution in changing environments. Princeton University
#'   Press.
#'
#' Hurlbert S.H. (1978) The measurement of niche overlap and some relatives.
#'   Ecology 59: 67-77.
#' @seealso [dv_composition()], [dv_accumulation()], [dv_overlap()].
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake"), ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count",
#'                 covariates = c("period", "size_class"))
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' dv_diversity(prep, rank = "family")
#' dv_diversity(prep, rank = "family", currency = "number", by = "period")
#' @export
dv_diversity <- function(prep, rank = "family", currency = NULL, by = NULL,
                         include_na = FALSE, min_stomachs = 1, ci = FALSE,
                         n_boot = 999, conf = 0.95, seed = NULL, boot_unit = NULL) {
  groups <- .dv_metric_groups(prep, by)
  rank <- .dv_match_rank(rank, prep$ranks)
  currency <- .dv_pick_currency(prep, currency)
  d0 <- .dv_with_keys(prep, rank, groups, include_na, extra = boot_unit)
  has_n <- !is.null(d0$.n); has_w <- !is.null(d0$.w)
  col <- switch(currency, weight = "weight", number = "number", records = "n_records",
                fo = "n_stomachs")
  core <- function(d) {
    a <- .dv_agg(d, prep$spec$stomach, has_n, has_w)
    gl <- unique(d$.key)
    nt <- tapply(as.character(d[[prep$spec$stomach]]), d$.key, function(z) length(unique(z)))
    cov <- tapply(!is.na(d$.lab), d$.key, mean)
    rows <- lapply(gl, function(k) {
      x <- if (is.null(a)) numeric(0) else a[[col]][a$.key == k]
      ix <- .dv_div_indices(x)
      data.frame(.key = k, metric = names(ix), estimate = as.numeric(ix),
                 n_stomachs = as.integer(nt[[k]]), coverage = round(100 * cov[[k]], 1),
                 stringsAsFactors = FALSE)
    })
    do.call(rbind, rows)
  }
  est <- if (isTRUE(ci))
    .dv_boot(d0, core, prep$spec$stomach, groups, n_boot, conf, seed, boot_unit,
             keys = c(".key", "metric"))
  else core(d0)
  if (isTRUE(ci)) est[est$metric == "richness", c("lo", "hi")] <- NA_real_
  if (.dv_is_estimated(prep)) est <- est[est$metric != "richness", , drop = FALSE]
  est <- est[order(est$.key), , drop = FALSE]
  est <- .dv_expand_key(est, groups)
  est <- est[est$n_stomachs >= min_stomachs, , drop = FALSE]
  .dv_result(est, method = "Diet diversity and niche breadth",
             reference = "Hill 1973; Levins 1968; Hurlbert 1978",
             denominator = paste("prey shares pooled over each group's stomachs, by", .dv_currency_label(prep, currency)),
             rank = rank, currency = .dv_currency_label(prep, currency),
             filters = c(if (!isTRUE(include_na)) "records not identified at rank left out",
                         if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs")),
             ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                          100 * conf, n_boot, boot_unit %||% .dv_unit(prep$spec, 1L)),
             seed = seed)
}

# Internal: incidence summary of one group: n stomachs, prey frequencies.
.dv_incidence <- function(lab, sid) {
  ok <- !is.na(lab)
  inc <- unique(data.frame(t = lab[ok], s = sid[ok], stringsAsFactors = FALSE))
  list(n = length(unique(sid)), f = as.integer(table(inc$t)))
}

# Internal: expected number of prey taxa in k stomachs drawn without
# replacement from n (sample-based rarefaction, Colwell et al. 2004):
# E[S_k] = sum_i 1 - C(n - f_i, k) / C(n, k).
.dv_rarefy <- function(f, n, k) {
  vapply(k, function(kk) sum(1 - exp(lchoose(n - f, kk) - lchoose(n, kk))), numeric(1))
}

# Internal: Chao2 richness, sample coverage (Chao & Jost 2012, incidence
# data) and the slope of the rarefaction curve at its end.
.dv_adequacy <- function(f, n) {
  S <- length(f); Q1 <- sum(f == 1); Q2 <- sum(f == 2); U <- sum(f)
  a <- (n - 1) / n
  chao2 <- if (n < 2 || !S) S else if (Q2 > 0) S + a * Q1^2 / (2 * Q2) else S + a * Q1 * (Q1 - 1) / 2
  cov <- if (!U || n < 2) NA_real_ else
    1 - Q1 / U * (if (Q1 + Q2 == 0) 0 else ((n - 1) * Q1 / ((n - 1) * Q1 + 2 * Q2)))
  slope <- if (n < 2) NA_real_ else S - .dv_rarefy(f, n, n - 1)
  c(n_taxa = S, chao2 = chao2, completeness = if (chao2 > 0) 100 * S / chao2 else NA_real_,
    coverage = 100 * cov, slope_end = slope, singletons = Q1, doubletons = Q2)
}

#' Prey accumulation and sample adequacy
#'
#' Have enough stomachs been examined to describe the diet? For each predator
#' (and each level of `by`), `dv_accumulation()` gives the expected number of
#' prey taxa at `rank` in 1, 2, ... n stomachs (sample-based rarefaction,
#' exact, without random orderings) and four measures of how complete the
#' sample is:
#' \describe{
#'   \item{`n_taxa`}{prey taxa observed.}
#'   \item{`chao2`, `completeness`}{Chao2 estimate of the total number of prey
#'     taxa from the taxa seen in one and two stomachs (bias-corrected form
#'     when none is seen in two), and the observed share of it, in %.}
#'   \item{`coverage`}{sample coverage for incidence data (Chao & Jost 2012),
#'     in %: the estimated share of the predator's prey occurrences that
#'     belong to taxa already seen.}
#'   \item{`slope_end`}{new taxa expected from one more stomach at the end of
#'     the curve. Bizzarro et al. (2007) took a curve as levelled off when
#'     a line fitted through its last four points had a slope of 0.05 or
#'     less; `slope_end` measures the same gain over the last stomach of the
#'     exact curve, and the same threshold is commonly applied to it.}
#' }
#'
#' @inheritParams dv_composition
#' @param plot If `TRUE`, also draw the curves (plotly), returned in the
#'   attribute `"plot"`.
#' @param ci,n_boot,conf,seed,boot_unit Kept for a common signature with the other
#'   metrics; `ci = TRUE` warns that no interval is given.
#' @return A [dv_result]: the group columns, `metric`, `estimate`,
#'   `n_stomachs` and `coverage` (identification
#'   coverage at `rank`, not the sample coverage, which is the metric
#'   `coverage`). The curve is in the attribute `"curve"`: the group columns,
#'   `stomachs`, `expected_taxa`.
#' @references
#' Chao A. (1987) Estimating the population size for capture-recapture data
#'   with unequal catchability. Biometrics 43: 783-791.
#'
#' Colwell R.K., Mao C.X. & Chang J. (2004) Interpolating, extrapolating, and
#'   comparing incidence-based species accumulation curves. Ecology 85:
#'   2717-2727.
#'
#' Chao A. & Jost L. (2012) Coverage-based rarefaction and extrapolation:
#'   standardizing samples by completeness rather than size. Ecology 93:
#'   2533-2547.
#'
#' Bizzarro J.J., Robinson H.J., Rinewalt C.S. & Ebert D.A. (2007)
#'   Comparative feeding ecology of four sympatric skate species off central
#'   California, USA. Environmental Biology of Fishes 80: 197-220.
#' @seealso [dv_diversity()], [dv_composition()].
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake"), ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count",
#'                 covariates = c("period", "size_class"))
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' acc <- dv_accumulation(prep, rank = "family")
#' acc[acc$metric %in% c("n_taxa", "chao2", "slope_end"), ]
#' head(attr(acc, "curve"))
#' @export
dv_accumulation <- function(prep, rank = "family", by = NULL, include_na = FALSE,
                            min_stomachs = 1, ci = FALSE, n_boot = 999, conf = 0.95,
                            seed = NULL, boot_unit = NULL, plot = FALSE) {
  .dv_refuse_estimated(prep, "dv_accumulation()")
  groups <- .dv_metric_groups(prep, by)
  rank <- .dv_match_rank(rank, prep$ranks)
  core <- function(d) {
    p <- prep; p$data <- d
    r <- .dv_records(p, rank, groups, include_na)
    keys <- sort(unique(r$key))
    out <- do.call(rbind, lapply(keys, function(k) {
      ix <- r$key == k
      inc <- .dv_incidence(r$lab[ix], r$sid[ix])
      a <- .dv_adequacy(inc$f, inc$n)
      data.frame(.key = k, metric = names(a), estimate = as.numeric(a),
                 n_stomachs = inc$n, coverage = round(100 * mean(!is.na(r$lab[ix])), 1),
                 stringsAsFactors = FALSE)
    }))
    cbind(.dv_key_cols(out$.key, groups), out[setdiff(names(out), ".key")])
  }
  if (isTRUE(ci))
    warning("dv_accumulation() gives no bootstrap interval: a resample misses the rare ",
            "prey, so intervals for the number of taxa and Chao2 sit below the observed ",
            "values. The measures describe the sample as it is.", call. = FALSE)
  est <- core(prep$data)
  est <- est[est$n_stomachs >= min_stomachs, , drop = FALSE]

  r <- .dv_records(prep, rank, groups, include_na)
  curve <- do.call(rbind, lapply(sort(unique(r$key)), function(k) {
    ix <- r$key == k
    inc <- .dv_incidence(r$lab[ix], r$sid[ix])
    if (inc$n < min_stomachs) return(NULL)
    kk <- seq_len(inc$n)
    data.frame(.key = k, stomachs = kk, expected_taxa = .dv_rarefy(inc$f, inc$n, kk),
               stringsAsFactors = FALSE)
  }))
  if (!is.null(curve))
    curve <- cbind(.dv_key_cols(curve$.key, groups), curve[c("stomachs", "expected_taxa")])
  res <- .dv_result(est, method = "Prey accumulation and sample adequacy",
                    reference = "Chao 1987; Colwell et al. 2004; Chao & Jost 2012; Bizzarro et al. 2007",
                    denominator = "stomachs with food in each group",
                    rank = rank, currency = "incidence",
                    filters = c(if (!isTRUE(include_na)) "records not identified at rank left out",
                                if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs")))
  attr(res, "curve") <- curve
  if (isTRUE(plot) && !is.null(curve)) {
    lab <- do.call(paste, c(curve[groups], sep = " | "))
    pl <- plotly::plot_ly()
    for (g in unique(lab)) {
      cc <- curve[lab == g, ]
      pl <- plotly::add_lines(pl, x = cc$stomachs, y = cc$expected_taxa, name = g)
    }
    attr(res, "plot") <- plotly::layout(pl, xaxis = list(title = "Stomachs"),
                                        yaxis = list(title = paste("Expected prey taxa (", rank, ")")))
  }
  res
}
