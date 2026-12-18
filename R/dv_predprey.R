# Preserve existing labels when unambiguous. Never aggregate distinct
# groups under one display label (e.g. "A | B", "C" vs "A", "B | C").
.dv_pp_guard <- function(d, groups) {
  if (!length(groups) || !all(groups %in% names(d))) return(invisible(NULL))
  parts <- lapply(groups, function(g) as.character(d[[g]]))
  ok <- Reduce(`&`, lapply(parts, function(x) !is.na(x) & nzchar(x)))
  parts <- lapply(parts, function(x) x[ok])
  if (any(vapply(parts, function(x) any(grepl("[\r\t]", x)), logical(1))))
    stop("Control character in a grouping value.", call. = FALSE)
  if (length(groups) > 1L) {
    keys <- do.call(paste, c(parts, sep = "\r"))
    if (anyDuplicated(gsub("\r", " | ", unique(keys), fixed = TRUE)))
      stop("Ambiguous group labels: rename grouping values containing ' | '.",
           call. = FALSE)
  }
  invisible(NULL)
}

# ---- Predator-prey relationships ---------------------------------------------
# dv_foodweb(): predator x prey shares at one rank, in every currency
# dv_overlap(): diet overlap (Schoener, Pianka, Morisita-Horn, Jaccard) between
#   predators or strata
# dv_size_diet(): diet composition by predator size class, as a table or a figure

# Internal: one row per group x taxon at one rank, with the raw sums needed by
# every function of this file. `groups` are data columns (the predator first).
# Denominators: n_total is the number of stomachs of the group in the data,
# whatever `include_na`; the sums of records, numbers and weight run over the
# kept rows only, so that with include_na = FALSE the shares are shares of the
# identified material.
.dv_pp_table <- function(prep, rank, groups, include_na) {
  stopifnot(inherits(prep, "dietview_prep"))
  d <- prep$data
  rank <- .dv_match_rank(rank, prep$ranks)
  reserved <- intersect(groups, c(".key", "taxon", "n_stomachs", "n_total", "n_records",
                                  "number", "weight", "pct_fo", "pct_weight", "pct_number", "pct_records"))
  if (length(reserved))
    stop("Grouping columns conflict with output columns: ", paste(reserved, collapse = ", "),
         ". Rename them before preparing the data.", call. = FALSE)
  miss <- setdiff(groups, names(d))
  if (length(miss)) stop("column(s) not found in the data: ",
                         paste(miss, collapse = ", "), call. = FALSE)
  .dv_pp_guard(d, groups)
  sid <- as.character(d[[prep$spec$stomach]])
  key <- if (length(groups) == 1L) as.character(d[[groups]])
         else do.call(paste, c(lapply(groups, function(g) as.character(d[[g]])), sep = "\r"))
  ok_key <- !is.na(key)
  for (g in groups) ok_key <- ok_key & !is.na(d[[g]]) & as.character(d[[g]]) != ""
  lab <- .dv_taxon_label(d, prep$ranks, rank)
  if (isTRUE(include_na)) lab[is.na(lab) | lab == ""] <- "NA"
  keep <- ok_key & !is.na(lab)

  wcol <- prep$spec$weight; ccol <- prep$spec$count
  w <- if (!is.null(wcol) && wcol %in% names(d)) .dv_as_num(d[[wcol]]) else rep(NA_real_, nrow(d))
  n <- if (!is.null(ccol) && ccol %in% names(d)) .dv_as_num(d[[ccol]]) else rep(NA_real_, nrow(d))

  n_total <- tapply(sid[ok_key], key[ok_key], function(z) length(unique(z)))
  k <- key[keep]; t <- lab[keep]; s <- sid[keep]
  cell <- paste(k, t, sep = "\t")
  first <- !duplicated(cell)
  # missing values are not zeros: the sum of the measured records, NA when
  # none of a cell's records was measured
  sum0 <- function(v) { v <- v[keep]
    tapply(v, cell, function(z) if (all(is.na(z))) NA_real_ else sum(z, na.rm = TRUE)) }
  out <- data.frame(
    .key       = k[first],
    taxon      = t[first],
    n_stomachs = as.integer(tapply(s, cell, function(z) length(unique(z)))[cell[first]]),
    n_records  = as.integer(table(cell)[cell[first]]),
    number     = as.numeric(sum0(n)[cell[first]]),
    weight     = as.numeric(sum0(w)[cell[first]]),
    stringsAsFactors = FALSE)
  out$n_total <- as.integer(n_total[out$.key])
  grp <- if (nrow(out)) strsplit(out$.key, "\r", fixed = TRUE) else list()
  for (i in seq_along(groups))
    out[[groups[i]]] <- vapply(grp, `[`, character(1), i)
  attr(out, "has") <- c(weight = !is.null(wcol) && wcol %in% names(d),
                        number = !is.null(ccol) && ccol %in% names(d))
  attr(out, "rank") <- rank
  out
}

# Internal: shares within each group (in %)
.dv_pp_shares <- function(tb) {
  tot <- function(v) stats::ave(v, tb$.key, FUN = function(z) sum(z, na.rm = TRUE))
  pct <- function(v) { s <- tot(v); ifelse(!is.na(v) & s > 0, 100 * v / s, NA_real_) }
  tb$pct_fo      <- 100 * tb$n_stomachs / tb$n_total
  tb$pct_records <- pct(tb$n_records)
  tb$pct_number  <- if (attr(tb, "has")[["number"]]) pct(tb$number) else rep(NA_real_, nrow(tb))
  tb$pct_weight  <- if (attr(tb, "has")[["weight"]]) pct(tb$weight) else rep(NA_real_, nrow(tb))
  tb
}

.dv_pp_currency <- function(currency, tb, allow_fo = TRUE) {
  col <- switch(currency, weight = "pct_weight", records = "pct_records",
                number = "pct_number", fo = "pct_fo")
  if (currency == "weight" && !attr(tb, "has")[["weight"]])
    stop("currency = 'weight' needs `weight` in the spec.", call. = FALSE)
  if (currency == "number" && !attr(tb, "has")[["number"]])
    stop("currency = 'number' needs `count` in the spec.", call. = FALSE)
  col
}

#' Predator x prey food web at one taxonomic rank
#'
#' The diet of every predator at one rank, as a long table or a predator x prey
#' matrix: the trophic links of the data, with the share of each prey in each
#' currency. This is the table behind a food-web heatmap, a sankey or a network
#' of who eats whom.
#' It describes the feeding links observed in the stomachs, at the resolution
#' of the identifications; it is not a model of energy flow through a food web.
#'
#' Four currencies are given side by side, each with its own denominator:
#' `pct_fo` is the share of the predator's stomachs holding the prey (frequency
#' of occurrence, over stomachs with records; it does not sum to 100),
#' `pct_records` the share of its prey records, `pct_number` the share of its
#' prey individuals (needs `count` in the spec) and `pct_weight` the share of
#' its prey weight (needs `weight`). The last three sum to 100 within a
#' predator. `pct_weight` is a share in the unit of `weight`: volume, reads,
#' RRA or proportions when `weight_type` says so (see [dv_spec()]). With
#' `weight_type = "estimated"`, only the contributions are given (`weight`,
#' `pct_weight`); the columns of observed prey (`n_stomachs`, `n_records`,
#' `number`, `pct_fo`, `pct_records`, `pct_number`) are `NA`: every source
#' has an estimated contribution above 0, so presence means nothing.
#'
#' A missing weight or count is "not measured", not 0: shares are shares of
#' the measured records, and a prey never weighed (or counted) in a group
#' gets `NA`. A long table with no row means that no prey is identified at
#' `rank`; the matrix then stops with a message.
#'
#' Unlike the metrics added in 0.2.0, `include_na` is `TRUE` by default here,
#' as in DietView 0.1.0.
#'
#' Prey not identified at `rank` form an explicit `"NA"` prey with
#' `include_na = TRUE` (default), so the shares stay shares of everything the
#' predator ate. With `include_na = FALSE` they are dropped before the shares
#' are computed: the shares become shares of the material identified at that
#' rank, and `n_total` (the denominator of `pct_fo`) still counts every stomach.
#'
#' @param prep A `dietview_prep` from [dv_prepare()].
#' @param rank The rank of the prey (one of `prep$ranks`, e.g. `"family"`;
#'   case-insensitive).
#' @param by Optional covariate column(s): one diet per predator and level (for
#'   example `"period"`).
#' @param include_na Keep the unidentified material as an `"NA"` prey.
#' @param format `"long"` (default: one row per predator x prey) or `"matrix"`
#'   (predators in rows, prey in columns, cells in `currency`, 0 where the
#'   prey was not observed in the predator's stomachs (which is not proof
#'   that it was never eaten), and `NA` across a whole row when the
#'   currency was not recorded for that predator, for example no weights).
#'   A recorded prey also has a missing cell if none of its values were measured.
#' @param currency For `format = "matrix"`: `"weight"`, `"records"`,
#'   `"number"` or `"fo"`. Default: weight if the spec has it, otherwise
#'   counts, otherwise records.
#' @return With `format = "long"`, a data.frame with the predator column, the
#'   `by` column(s), `taxon`, `n_stomachs` (stomachs holding the prey),
#'   `n_total` (stomachs of the predator), `n_records`, `number`, `weight`,
#'   `pct_fo`, `pct_records`, `pct_number` and `pct_weight`, sorted by predator
#'   and decreasing weight (or records). With `format = "matrix"`, a numeric
#'   matrix whose row names are the predators (with the `by` levels after
#'   `" | "`), and with the number of stomachs of each row in the attribute
#'   `"n_stomachs"`.
#' @seealso [dv_overlap()] for the diet overlap between the rows of this table,
#'   [dv_size_diet()] for the diet by size class.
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
#' fw <- dv_foodweb(prep, rank = "class")
#' head(fw[, c("predator_common", "taxon", "pct_fo", "pct_weight")])
#' round(dv_foodweb(prep, rank = "class", format = "matrix"), 1)[, 1:5]
#' @export
dv_foodweb <- function(prep, rank = "family", by = NULL, include_na = TRUE,
                       format = c("long", "matrix"),
                       currency = c("weight", "records", "number", "fo")) {
  format <- match.arg(format)
  currency <- if (missing(currency)) .dv_pick_currency(prep, NULL) else
    .dv_pick_currency(prep, match.arg(currency))
  pcol <- prep$spec$predator
  tb <- .dv_pp_shares(.dv_pp_table(prep, rank, c(pcol, by), include_na))
  if (format == "matrix") {
    if (!nrow(tb))
      stop("No prey identified at rank '", attr(tb, "rank"), "': there is no matrix to build.",
           call. = FALSE)
    col <- .dv_pp_currency(currency, tb)
    rows <- gsub("\r", " | ", tb$.key, fixed = TRUE)
    # Fill only absent combinations. A present but unmeasured prey stays NA.
    m <- tapply(tb[[col]], list(rows, tb$taxon), sum, default = 0)
    # 0 = prey not observed; a whole row of NA = the currency was not recorded for
    # that predator (no weight, no count), which is not a diet of zeros
    undefined <- tapply(tb[[col]], rows, function(v) all(is.na(v)))[rownames(m)]
    m[undefined %in% TRUE, ] <- NA
    if (any(undefined %in% TRUE))
      warning(sum(undefined), " row(s) have no ", currency, " recorded at this rank ",
              "and are NA: ", paste(utils::head(rownames(m)[undefined %in% TRUE], 5),
              collapse = ", "), call. = FALSE)
    storage.mode(m) <- "double"
    n_st <- tapply(tb$n_total, rows, `[`, 1)
    attr(m, "n_stomachs") <- n_st[rownames(m)]
    return(m)
  }
  ord_col <- if (attr(tb, "has")[["weight"]]) "pct_weight" else "pct_records"
  tb <- tb[order(tb$.key, -tb[[ord_col]], tb$taxon), , drop = FALSE]
  out <- tb[, c(pcol, by, "taxon", "n_stomachs", "n_total", "n_records", "number",
                "weight", "pct_fo", "pct_records", "pct_number", "pct_weight")]
  if (!attr(tb, "has")[["number"]]) out$number <- rep(NA_real_, nrow(out))
  if (!attr(tb, "has")[["weight"]]) out$weight <- rep(NA_real_, nrow(out))
  # estimated contributions: nothing observed in guts (stomachs, records,
  # counts) is reported, only the contributions
  if (.dv_is_estimated(prep))
    for (nm in c("n_stomachs", "n_records", "number", "pct_fo", "pct_records", "pct_number"))
      out[[nm]] <- rep(NA_real_, nrow(out))
  rownames(out) <- NULL
  attr(out, "rank") <- attr(tb, "rank")
  out
}

#' Diet overlap between predators, or between strata of one predator
#'
#' Pairwise diet overlap at one rank, from the diet shares of [dv_foodweb()]:
#' between predators (the default), or between any grouping, such as the size
#' classes or the periods of one predator.
#'
#' * Schoener's index, C = 1 - sum(|p_j - p_k|) / 2, with p_j and p_k the
#'   diet shares of the two groups over the same prey, is the share of the
#'   diet the two groups have in common (0 = no prey in common, 1 = identical
#'   diets). Values above 0.6 are often read as a biologically significant
#'   overlap (Wallace 1981).
#' * Pianka's index, O = sum(p_j p_k) / sqrt(sum(p_j^2) sum(p_k^2)), is the
#'   cosine between the two diets, also from 0 to 1.
#'
#' Unidentified material is left out by default (`include_na = FALSE`): two
#' predators that both hold much digested, unidentified material are not
#' eating the same prey, and counting `"NA"` as a shared prey would inflate the
#' overlap. The index is then conditional on the identified material: it
#' compares the diets as far as they were identified at that rank, and says
#' nothing about the unidentified part. The attribute `"coverage"` gives, for
#' each group, the share of its diet (in `currency`) identified at the rank, so
#' that an overlap computed on 30% of a diet can be read as such. Overlap also
#' depends on the rank: at class level most fish predators overlap; at species
#' level few do. Report the rank, and the coverage, with the index.
#'
#' @inheritParams dv_foodweb
#' @param group Column(s) defining the diets to compare. Default: the predator
#'   column. With several columns, each combination is one diet (for example
#'   `c("predator_common", "period")`).
#' @param currency `"weight"`, `"records"` or `"number"`: the shares
#'   compared. Default: weight if the spec has it, otherwise counts, otherwise
#'   records. Frequency of occurrence is not a share of the diet and is not
#'   accepted.
#' @param index `"schoener"` (default), `"pianka"`, `"morisita_horn"` or
#'   `"jaccard"`. Schoener's index is the shared proportion,
#'   `1 - 0.5 * sum|p_a - p_b|` (it is 1 minus the Bray-Curtis dissimilarity of
#'   the shares). Pianka's is the cosine of the two share vectors.
#'   Morisita-Horn, `2 * sum(p_a p_b) / (sum p_a^2 + sum p_b^2)`, weighs the
#'   dominant prey and is little affected by the number of prey. Jaccard uses
#'   presence only: prey shared over prey eaten by either. Presence follows the
#'   retained records, even if mass or count is missing. Coverage for this
#'   index is based on records regardless of the selected currency.
#' @param min_stomachs Groups with fewer stomachs are left out (default 1).
#' @param format `"matrix"` (default) or `"long"`: one row per pair of groups,
#'   a [dv_result] with the stomachs and coverage of both groups.
#' @param ci Bootstrap percentile intervals (`format = "long"` only). The
#'   stomachs of each group are resampled, so both diets vary. Jaccard counts
#'   presences only: a resample misses rare prey, so its interval tends to sit
#'   a little low (on the sGSL data, 7 of 780 pairs had the estimate above the
#'   interval); prefer the share-based indices when intervals matter.
#'   Schoener's index is biased low in small samples (sampling noise adds
#'   differences between the two diets): in simulations with 100 stomachs
#'   per group it was 0.04 below the true overlap and its 95% interval
#'   covered it in 82% of samples; Pianka and Morisita-Horn were nearly
#'   unbiased (0.02 low or less, coverage 94-96%).
#' @param n_boot,conf,seed,boot_unit Bootstrap settings, as in
#'   [dv_composition()].
#' @return With `format = "matrix"`, a symmetric matrix of overlaps with 1 on the diagonal, the group
#'   labels as row and column names (combined with `" | "`), the number of
#'   stomachs of each group in the attribute `"n_stomachs"`, and in the
#'   attribute `"coverage"` the percentage of each group's diet, in `currency`,
#'   identified at `rank`. With `include_na = TRUE` it is 100: the index then
#'   uses all the material, the unidentified part as one more category, which
#'   does not mean that everything was identified. With `format = "long"`, a
#'   [dv_result]: `group_a`, `group_b`, `metric`, `estimate` (`lo`, `hi`),
#'   `n_stomachs_a`, `n_stomachs_b`, `coverage_a`, `coverage_b`.
#' @references Schoener, T. W. (1970). Nonsynchronous spatial overlap of
#'   lizards in patchy habitats. *Ecology*, 51, 408-418.
#'   Pianka, E. R. (1973). The structure of lizard communities. *Annual Review
#'   of Ecology and Systematics*, 4, 53-74.
#'   Wallace, R. K. (1981). An assessment of diet-overlap indexes. *Transactions
#'   of the American Fisheries Society*, 110, 72-76.
#'   Horn, H. S. (1966). Measurement of "overlap" in comparative ecological
#'   studies. *The American Naturalist*, 100, 419-424.
#'   Jaccard, P. (1912). The distribution of the flora in the alpine zone.
#'   *New Phytologist*, 11, 37-50.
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
#' round(dv_overlap(prep, rank = "family"), 2)
#' # one predator, between its two periods
#' cod <- prep; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
#' round(dv_overlap(cod, rank = "family", group = "period"), 2)
#' # pairs with intervals
#' \donttest{
#' # Small demonstration only. Use more replicates for inference.
#' dv_overlap(prep, rank = "family", index = "morisita_horn", format = "long",
#'            ci = TRUE, n_boot = 19, seed = 1)
#' }
#' @export
dv_overlap <- function(prep, rank = "family", group = NULL,
                       currency = c("weight", "records", "number"),
                       index = c("schoener", "pianka", "morisita_horn", "jaccard"),
                       include_na = FALSE, min_stomachs = 1,
                       format = c("matrix", "long"), ci = FALSE, n_boot = 999,
                       conf = 0.95, seed = NULL, boot_unit = NULL) {
  currency <- if (missing(currency)) .dv_pick_currency(prep, NULL) else
    .dv_pick_currency(prep, match.arg(currency))
  index <- match.arg(index)
  if (index == "jaccard") {
    .dv_refuse_estimated(prep, "The Jaccard overlap")
    currency <- "records"
  }
  format <- match.arg(format)
  if (is.null(group)) group <- prep$spec$predator
  if (!is.numeric(min_stomachs) || length(min_stomachs) != 1L ||
      !is.finite(min_stomachs) || min_stomachs < 1 || min_stomachs != floor(min_stomachs))
    stop("min_stomachs must be a positive whole number.", call. = FALSE)
  if (isTRUE(ci) && format == "matrix")
    stop("Intervals come in the long format: use format = \"long\" with ci = TRUE.",
         call. = FALSE)
  if (format == "long")
    return(.dv_overlap_long(prep, rank, group, currency, index, include_na,
                            min_stomachs, ci, n_boot, conf, seed, boot_unit))
  tb <- .dv_pp_shares(.dv_pp_table(prep, rank, group, include_na))
  col <- .dv_pp_currency(currency, tb)
  tb <- tb[tb$n_total >= min_stomachs, , drop = FALSE]
  rows <- gsub("\r", " | ", tb$.key, fixed = TRUE)
  m <- tapply(tb[[col]] / 100, list(rows, tb$taxon), sum)
  # a group with nothing in this currency (e.g. no weight recorded) has no diet
  # to compare: left out, rather than given an all-zero diet (Schoener 0.5,
  # Pianka NaN against every other group)
  empty <- rowSums(m, na.rm = TRUE) == 0
  if (any(empty)) {
    warning(sum(empty), " group(s) have no ", currency, " at this rank and are ",
            "left out: ", paste(utils::head(rownames(m)[empty], 5), collapse = ", "),
            if (sum(empty) > 5) ", ..." else "", call. = FALSE)
    m <- m[!empty, , drop = FALSE]
  }
  m[is.na(m)] <- 0
  g <- rownames(m); k <- length(g)
  if (k < 2L)
    stop("Fewer than two groups have prey identified at rank '", attr(tb, "rank"), "' in ",
         currency, ": there is no pair to compare.", call. = FALSE)
  o <- .dv_overlap_matrix(m, index)
  n_st <- tapply(tb$n_total, rows, `[`, 1)
  attr(o, "n_stomachs") <- n_st[g]
  attr(o, "coverage") <- .dv_coverage(prep, rank, group, currency, include_na)[g]
  attr(o, "index") <- index; attr(o, "rank") <- attr(tb, "rank")
  o
}

# Internal: pairwise overlap of the rows of a share matrix (rows sum to 1).
.dv_overlap_index <- function(pa, pb, index) {
  switch(index,
    schoener = 1 - 0.5 * sum(abs(pa - pb)),
    pianka = sum(pa * pb) / sqrt(sum(pa^2) * sum(pb^2)),
    morisita_horn = 2 * sum(pa * pb) / (sum(pa^2) + sum(pb^2)),
    jaccard = { a <- pa > 0; b <- pb > 0; u <- sum(a | b); if (u) sum(a & b) / u else NA_real_ })
}

.dv_overlap_matrix <- function(m, index) {
  g <- rownames(m); k <- length(g)
  o <- matrix(1, k, k, dimnames = list(g, g))
  for (a in seq_len(k - 1L)) for (b in (a + 1L):k)
    o[a, b] <- o[b, a] <- .dv_overlap_index(m[a, ], m[b, ], index)
  o
}

# Internal: dv_overlap(format = "long"): one row per pair of groups, as a
# dv_result, with bootstrap intervals on request (stomachs resampled within
# each group, so both diets vary).
.dv_overlap_long <- function(prep, rank, group, currency, index, include_na,
                             min_stomachs, ci, n_boot, conf, seed, boot_unit) {
  rank <- .dv_match_rank(rank, prep$ranks)
  .dv_pp_guard(prep$data, group)
  d0 <- .dv_with_keys(prep, rank, group, include_na, extra = boot_unit)
  has_n <- !is.null(d0$.n); has_w <- !is.null(d0$.w)
  if (currency == "weight" && !has_w)
    stop("currency = 'weight' needs `weight` in the spec.", call. = FALSE)
  if (currency == "number" && !has_n)
    stop("currency = 'number' needs `count` in the spec.", call. = FALSE)
  col <- switch(currency, weight = "weight", number = "number", records = "n_records")
  nt0 <- tapply(as.character(d0[[prep$spec$stomach]]), d0$.key, function(z) length(unique(z)))
  keep_g <- names(nt0)[nt0 >= min_stomachs]
  d0 <- d0[d0$.key %in% keep_g, , drop = FALSE]
  core <- function(d) {
    a <- .dv_agg(d, prep$spec$stomach, has_n, has_w)
    if (is.null(a)) return(NULL)
    v <- a[[col]]; v[is.na(v)] <- 0
    m <- tapply(v, list(a$.key, a$taxon), sum); m[is.na(m)] <- 0
    m <- m[rowSums(m) > 0, , drop = FALSE]
    m <- m / rowSums(m)
    g <- rownames(m); k <- length(g)
    if (k < 2L) return(NULL)
    pr <- utils::combn(k, 2)
    data.frame(.a = g[pr[1, ]], .b = g[pr[2, ]],
               pair = paste(g[pr[1, ]], g[pr[2, ]], sep = "\t"), metric = index,
               estimate = vapply(seq_len(ncol(pr)), function(j)
                 .dv_overlap_index(m[pr[1, j], ], m[pr[2, j], ], index), numeric(1)),
               stringsAsFactors = FALSE)
  }
  est <- core(d0)
  if (is.null(est))
    stop("Fewer than two groups have prey identified at rank '", rank, "' in ", currency,
         ": there is no pair to compare.", call. = FALSE)
  lost <- setdiff(keep_g, c(est$.a, est$.b))
  if (length(lost))
    warning(length(lost), " group(s) have no ", currency, " at this rank and are left out: ",
            paste(utils::head(gsub("\r", " | ", lost, fixed = TRUE), 5), collapse = ", "),
            call. = FALSE)
  if (isTRUE(ci)) {
    b <- .dv_boot(d0, function(d) { r <- core(d); if (is.null(r)) r else r[c("pair", "metric", "estimate")] },
                  prep$spec$stomach, group, n_boot, conf, seed, boot_unit,
                  keys = c("pair", "metric"))
    est$lo <- b$lo[match(est$pair, b$pair)]; est$hi <- b$hi[match(est$pair, b$pair)]
    est$n_boot_ok <- b$n_boot_ok[match(est$pair, b$pair)]
  }
  nt <- tapply(as.character(d0[[prep$spec$stomach]]), d0$.key, function(z) length(unique(z)))
  cov <- .dv_coverage(prep, rank, group, currency, include_na)
  lab <- function(k) gsub("\r", " | ", k, fixed = TRUE)
  out <- data.frame(group_a = lab(est$.a), group_b = lab(est$.b), metric = est$metric,
                    estimate = est$estimate, stringsAsFactors = FALSE)
  if (isTRUE(ci)) { out$lo <- est$lo; out$hi <- est$hi; out$n_boot_ok <- est$n_boot_ok }
  out$n_stomachs_a <- as.integer(nt[est$.a]); out$n_stomachs_b <- as.integer(nt[est$.b])
  out$coverage_a <- round(as.numeric(cov[lab(est$.a)]), 1)
  out$coverage_b <- round(as.numeric(cov[lab(est$.b)]), 1)
  ref <- switch(index, schoener = "Schoener 1970", pianka = "Pianka 1973",
                morisita_horn = "Horn 1966", jaccard = "Jaccard 1912")
  .dv_result(out, method = paste("Diet overlap:", index),
             reference = ref, denominator = if (index == "jaccard")
               "distinct prey recorded in either group at the chosen rank" else
               paste("prey shares by", .dv_currency_label(prep, currency),
                                                  "identified at rank in each group"),
             rank = rank, currency = .dv_currency_label(prep, currency),
             filters = c(if (!isTRUE(include_na)) "records not identified at rank left out",
                         if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs")),
             ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                          100 * conf, n_boot, boot_unit %||% .dv_unit(prep$spec, 1L)),
             seed = seed)
}

# Internal: percentage of each group's diet (in `currency`) identified at `rank`
.dv_coverage <- function(prep, rank, group, currency, include_na) {
  full <- .dv_pp_shares(.dv_pp_table(prep, rank, group, include_na = TRUE))
  col <- .dv_pp_currency(currency, full)
  rows <- gsub("\r", " | ", full$.key, fixed = TRUE)
  if (isTRUE(include_na)) {
    cv <- tapply(full[[col]], rows, function(v) if (all(is.na(v))) NA_real_ else 100)
  } else {
    v <- ifelse(full$taxon == "NA", 0, full[[col]])
    cv <- tapply(v, rows, function(z) if (all(is.na(z))) NA_real_ else sum(z, na.rm = TRUE))
  }
  stats::setNames(as.numeric(cv), names(cv))
}

# Internal: order the levels of a size column (factor levels, else by the
# first number in the label, so "[5, 10)" comes before "[10, 20)")
.dv_size_order <- function(x) {
  if (is.factor(x)) return(levels(droplevels(x)))
  u <- unique(as.character(x[!is.na(x)]))
  num <- suppressWarnings(as.numeric(sub("^[^0-9.-]*(-?[0-9.]+).*$", "\\1", u)))
  if (all(is.na(num))) sort(u) else u[order(num, u)]
}

#' Diet by predator size class
#'
#' How the diet of a predator changes as it grows: the diet composition at one
#' rank in each size class, as a table or as stacked bars (one bar per size
#' class, one panel per predator). Use length bins made with [cut()], the
#' maturity classes of the data, or any other size covariate.
#'
#' Size classes are ordered by their factor levels, or else by the first
#' number of their label (`"[5, 10)"` before `"[10, 20)"`). The figure keeps the
#' `top` prey with the largest share over all bars and lumps the others into
#' `"Other prey"` (gray); unidentified material stays a white `"NA"` segment,
#' so each bar sums to 100. Each bar is labeled with its number of stomachs:
#' read classes with few stomachs with care.
#'
#' @inheritParams dv_foodweb
#' @param size The size column, for example `"size_bin"` or `"size_class"`.
#' @param currency `"weight"`, `"records"` or `"number"`. Default: weight if
#'   the spec has it, otherwise counts, otherwise records.
#' @param top Number of prey kept in the figure (default 8).
#' @param plot `TRUE` (default) for a plotly figure, `FALSE` for the table.
#' @param colors Optional label-keyed palette (as from [dv_palette()]).
#'   Default: [dv_palette()] of every taxon label of `prep`, the colors of the
#'   sunburst and the dashboard; when two of the prey drawn would share a
#'   color, the smaller one takes a free color. A palette given here is used
#'   as is.
#' @return With `plot = FALSE`, the long table of [dv_foodweb()] with `by =
#'   size`, the size column as a factor in size order. With `plot = TRUE`, a
#'   plotly figure.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' cod <- dat[dat$predator_common == "Atlantic cod", ]
#' # Keep complete stomachs for this small illustration.
#' ids <- head(unique(cod$stomach_id), 100L)
#' cod <- cod[as.character(cod$stomach_id) %in% as.character(ids), ]
#' cod$size_bin <- cut(cod$length_cm, c(0, 10, 20, 30, 40, 50, 60, 70, 100), right = FALSE)
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count",
#'                 covariates = "size_bin")
#' prep <- dv_prepare(cod, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' tb <- dv_size_diet(prep, size = "size_bin", rank = "class", plot = FALSE)
#' head(tb[, c("size_bin", "taxon", "n_total", "pct_weight")])
#' dv_size_diet(prep, size = "size_bin", rank = "order")
#' @export
dv_size_diet <- function(prep, size, rank = "class",
                         currency = c("weight", "records", "number"),
                         top = 8, include_na = TRUE, plot = TRUE, colors = NULL) {
  # default as in dv_foodweb(): weight if the spec has it, else counts, else
  # records; .dv_pick_currency() refuses records and counts for estimated
  # contributions
  currency <- if (missing(currency)) .dv_pick_currency(prep, NULL) else
    .dv_pick_currency(prep, match.arg(currency))
  if (missing(size) || !is.character(size) || length(size) != 1L)
    stop("Name the size column: `size = \"size_bin\"`.", call. = FALSE)
  if (!size %in% names(prep$data)) stop("`size` column not found: ", size, call. = FALSE)
  lev <- .dv_size_order(prep$data[[size]])
  tb <- dv_foodweb(prep, rank = rank, by = size, include_na = include_na)
  rank_used <- attr(tb, "rank")
  tb[[size]] <- factor(tb[[size]], levels = lev)
  pcol <- prep$spec$predator
  tb <- tb[order(tb[[pcol]], tb[[size]]), , drop = FALSE]
  rownames(tb) <- NULL
  if (!isTRUE(plot)) return(tb)

  col <- switch(currency, weight = "pct_weight", records = "pct_records",
                number = "pct_number")
  if (all(is.na(tb[[col]])))
    stop("currency = '", currency, "' needs `", if (currency == "weight") "weight"
         else "count", "` in the spec.", call. = FALSE)
  # the `top` prey over all bars (summed share), the rest lumped
  real <- tb$taxon != "NA"
  score <- tapply(tb[[col]][real], tb$taxon[real], function(v) sum(v, na.rm = TRUE))
  keep <- names(sort(score, decreasing = TRUE))[seq_len(min(top, length(score)))]
  tb$prey <- ifelse(tb$taxon == "NA", "NA", ifelse(tb$taxon %in% keep, tb$taxon, "Other prey"))
  a0 <- data.frame(prey = tb$prey, .pred = as.character(tb[[pcol]]),
                   .size = as.character(tb[[size]]), v = tb[[col]], stringsAsFactors = FALSE)
  # a size class with nothing in this currency (no weight recorded) has no
  # composition to draw: it is left out with a warning, not drawn as an empty bar
  cls <- paste(a0$.pred, a0$.size, sep = "\r")
  undefined <- tapply(a0$v, cls, function(v) all(is.na(v)))
  if (any(undefined)) {
    warning(sum(undefined), " size class(es) have no ", currency, " recorded and ",
            "are left out of the figure: ",
            paste(utils::head(gsub("\r", " ", names(undefined)[undefined], fixed = TRUE), 5),
                  collapse = ", "), call. = FALSE)
    a0 <- a0[!cls %in% names(undefined)[undefined], , drop = FALSE]
  }
  a0$v[is.na(a0$v)] <- 0
  agg <- stats::aggregate(v ~ prey + .pred + .size, data = a0, FUN = sum)
  nst <- unique(data.frame(.pred = as.character(tb[[pcol]]), .size = as.character(tb[[size]]),
                           n = tb$n_total, stringsAsFactors = FALSE))
  # default: the palette of every label of the prepared data, as in the
  # sunburst and the dashboard, so a prey keeps its color across figures;
  # two prey drawn here never share a color (the palette has 20 colors for
  # every label of the data), the larger prey keeping the common one
  if (is.null(colors)) {
    colors <- dv_palette(.dv_fill_na(unlist(prep$data[prep$ranks], use.names = FALSE)))
    colors <- .dv_distinct_colors(colors, keep)
  }
  colors["Other prey"] <- "#BDBDBD"; colors["NA"] <- "#FFFFFF"
  stack <- c(rev(keep), "Other prey", "NA")
  stack <- stack[stack %in% agg$prey]
  wlab <- switch(prep$spec$weight_type %||% "mass", mass = "Share of prey weight (%)",
                 volume = "Share of prey volume (%)", reads = "Share of reads (%)",
                 rra = "Relative read abundance (%)", proportion = "Share given by the user (%)",
                 estimated = "Estimated contribution (%)")
  ylab <- switch(currency, weight = wlab,
                 records = "Share of prey records (%)", number = "Share of prey individuals (%)")
  preds <- unique(as.character(tb[[pcol]]))
  panels <- lapply(seq_along(preds), function(ip) {
    p <- preds[ip]
    a <- agg[agg$.pred == p, , drop = FALSE]
    n <- nst[nst$.pred == p, , drop = FALSE]
    xl <- levels(tb[[size]])[levels(tb[[size]]) %in% as.character(n$.size) &
                             levels(tb[[size]]) %in% a$.size]
    xt <- paste0(xl, "<br>n=", n$n[match(xl, n$.size)])
    fig <- plotly::plot_ly()
    for (s in stack) {
      v <- a$v[a$prey == s][match(xl, a$.size[a$prey == s])]
      v[is.na(v)] <- 0
      fig <- plotly::add_trace(fig, type = "bar", x = xt, y = v, name = s,
        legendgroup = s, showlegend = ip == 1L,
        marker = list(color = unname(colors[s]), line = list(color = "#8C8C8C", width = 0.5)),
        hovertemplate = paste0(s, ": %{y:.1f}%<extra>", p, "</extra>"))
    }
    plotly::layout(fig, barmode = "stack",
                   xaxis = list(title = list(text = paste(p, "-", size)), categoryorder = "array",
                                categoryarray = xt),
                   yaxis = list(title = list(text = ylab), range = c(0, 100)))
  })
  fig <- if (length(panels) == 1L) panels[[1]] else
    plotly::subplot(panels, nrows = length(panels), titleX = TRUE, titleY = TRUE,
                    margin = 0.06)
  plotly::layout(fig, barmode = "stack", legend = list(traceorder = "reversed"),
                 title = list(text = paste("Diet by", size, "at", tolower(rank_used), "level")))
}
