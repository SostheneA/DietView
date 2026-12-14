#' Build the multi-rank tree with within-rank importance
#'
#' Aggregates a set of records into a node table spanning all ranks.
#'
#' Three quantities are carried through the tree:
#' \itemize{
#' \item `value_item`: number of distinct prey items (terminal lineages) under
#'   the node.
#' \item `value_occ`: number of prey records assigned to the node, or, when
#'   `count_col` is given, the summed number of individuals (records with an
#'   empty count then contribute 0).
#' \item `value_w`: summed weight (a record without a weight adds nothing).
#' }
#'
#' Aggregation is done at the finest rank and rolled up, so a parent's value
#' equals the sum of its children. Every record reaches every rank, under a
#' taxon or under the unidentified (`"NA"`) node, so the denominator is the same
#' at every rank: all records (or individuals) and all weight. The columns
#' `pct_occ` (share of prey records, or numerical share %N with `count_col`) and
#' `pct_w` (weight share %W) therefore sum to 100% within each rank, the
#' unidentified node included. `pct_w` is a share of the measured weight: a
#' node none of whose records has a weight gets `NA`, not 0. Within each
#' parent, unidentified nodes are placed last.
#'
#' To build the tree from a prepared dataset with the columns of its spec, use
#' [dv_tree()].
#'
#' Lineage gaps (a rank absent from the reference taxonomy -- WoRMS, GBIF or a
#' user-supplied lineage -- above an identified taxon) are labeled
#' `"<ancestor> (no <rank>)"` by [dv_prepare()]; a data.frame passed here
#' directly is used as is, so such gaps appear as unidentified (`"NA"`) nodes.
#' Build the tree from a `dietview_prep`, or with [dv_tree()], to get the gap
#' labels.
#'
#' @param df A data.frame of records with the rank columns present.
#' @param ranks Ranks, coarse to fine.
#' @param weight_col Name of the weight column (or `NULL` -> zero weight).
#' @param count_col Name of a count column (or `NULL`: each record counts once).
#' @param rank_labels Optional display labels for the ranks.
#' @param weight_type What `weight_col` measures (`"mass"`, `"reads"`,
#'   `"rra"`, `"proportion"`, `"volume"` or `"estimated"`; see [dv_spec()]).
#'   It changes the labels of the weight views and is stored as the attribute
#'   `weight_type`. With `"estimated"`, `value_item`, `value_occ` and
#'   `pct_occ` are `NA`: every consumer has a row for every source, so a count
#'   or share of rows says nothing of the diet.
#' @return A `dietview_tree` data.frame: `id, label, parent, rank, value_item,
#'   value_occ, value_w, pct_occ, pct_w`, with the attributes `currency`
#'   (`"records"`, or `"numbers"` when `count_col` is given) and `weight_type`.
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
#' tree <- dv_build_tree(prep$data, prep$ranks, weight_col = spec$weight)
#' head(tree)
#' @export
dv_build_tree <- function(df, ranks,
                          weight_col = NULL, count_col = NULL,
                          rank_labels = NULL, weight_type = "mass") {
  weight_type <- match.arg(weight_type, c("mass", "reads", "rra", "proportion", "volume",
                                          "estimated"))
  df <- as.data.frame(df)
  if (!length(ranks) || anyDuplicated(ranks))
    stop("`ranks` must be unique rank column names.", call. = FALSE)
  if (!all(ranks %in% names(df)))
    stop("Rank column(s) not in the data: ", paste(setdiff(ranks, names(df)), collapse = ", "),
         ".", call. = FALSE)
  if (is.null(rank_labels)) rank_labels <- .dv_titlecase(ranks)
  n <- nrow(df)
  if (n == 0) {
    tree <- .dv_empty_tree()
    attr(tree, "weight_type") <- weight_type
    return(tree)
  }

  if (!is.null(count_col) && !count_col %in% names(df))
    stop("The count column `", count_col, "` is not in the data.", call. = FALSE)
  if (!is.null(weight_col) && !weight_col %in% names(df)) {
    warning("The weight column `", weight_col, "` is not in the data; weights ",
            "are treated as absent.", call. = FALSE)
    weight_col <- NULL
  }

  occ_unit <- if (is.null(count_col)) rep(1, n) else .dv_as_num(df[[count_col]])
  if (any(occ_unit < 0 | is.infinite(occ_unit), na.rm = TRUE))
    stop("The count column `", count_col, "` must be nonnegative and finite.", call. = FALSE)
  occ_unit[is.na(occ_unit)] <- 0
  if (!is.null(weight_col)) {
    wv <- .dv_as_num(df[[weight_col]])
    if (any(wv < 0 | is.infinite(wv), na.rm = TRUE))
      stop("The weight column `", weight_col, "` must be nonnegative and finite: shares ",
           "of the weight would fall outside 0-100%.", call. = FALSE)
  }

  w_val <- if (is.null(weight_col)) rep(0, n) else .dv_as_num(df[[weight_col]])
  w_known <- if (is.null(weight_col)) rep(0, n) else as.numeric(!is.na(w_val))
  w_val[is.na(w_val)] <- 0

  d <- df[, ranks, drop = FALSE]
  for (r in ranks) d[[r]] <- .dv_fill_na(d[[r]])
  d$occ_unit <- occ_unit
  d$w_val <- w_val
  d$w_known <- w_known

  leaves <- dplyr::summarise(
    dplyr::group_by(d, dplyr::across(dplyr::all_of(ranks))),
    value_item = 1,
    occ = sum(occ_unit),
    w = sum(w_val),
    wn = sum(w_known),
    .groups = "drop"
  )
  leaves <- as.data.frame(leaves)

  lvl <- lapply(seq_along(ranks), function(i) {
    cols_i <- ranks[seq_len(i)]
    g <- dplyr::summarise(
      dplyr::group_by(leaves, dplyr::across(dplyr::all_of(cols_i))),
      value_item = sum(value_item),
      value_occ = sum(occ),
      value_w = sum(w),
      value_wn = sum(wn),
      .groups = "drop"
    )
    g <- as.data.frame(g)
    # "|" separates ranks in node ids, so a "|" inside a label is escaped in
    # the id (the label itself is unchanged)
    parts <- lapply(g[cols_i], .dv_id_part)
    g$id <- do.call(paste, c(parts, sep = "|"))
    g$label <- g[[cols_i[length(cols_i)]]]
    g$parent <- if (i == 1) "" else do.call(paste, c(parts[-length(parts)], sep = "|"))
    g$rank <- rank_labels[i]
    g[, c("id", "label", "parent", "rank", "value_item", "value_occ", "value_w", "value_wn")]
  })

  tree <- as.data.frame(dplyr::bind_rows(lvl))

  rk_occ <- tapply(tree$value_occ, tree$rank, sum)
  rk_w <- tapply(tree$value_w, tree$rank, sum)

  denom_occ <- rk_occ[tree$rank]
  denom_w <- rk_w[tree$rank]

  tree$pct_occ <- ifelse(denom_occ > 0, 100 * tree$value_occ / denom_occ, NA_real_)
  tree$pct_w <- ifelse(denom_w > 0 & tree$value_wn > 0, 100 * tree$value_w / denom_w, NA_real_)
  tree$value_wn <- NULL
  # estimated contributions: every consumer has a row for every source, so a
  # share of rows says nothing about the diet
  if (weight_type == "estimated")
    for (nm in c("value_item", "value_occ", "pct_occ")) tree[[nm]] <- rep(NA_real_, nrow(tree))

  # reading order: rank, then parent, unidentified ("NA") last within a parent
  ord  <- order(match(tree$rank, rank_labels), tree$parent, tree$label == "NA", tree$label)
  tree <- tree[ord, , drop = FALSE]; rownames(tree) <- NULL

  class(tree) <- c("dietview_tree", "data.frame")
  attr(tree, "currency") <- if (is.null(count_col)) "records" else "numbers"
  attr(tree, "weight_type") <- weight_type
  tree
}

#' Importance table for one rank
#'
#' Convenience wrapper returning the within-rank importance for a single rank
#' (e.g. "Class"), sorted by share of prey records, the unidentified (`"NA"`)
#' row included.
#'
#' The shares are pooled: records, individuals and weights are summed over all
#' stomachs before dividing, so a full stomach weighs more than a nearly empty
#' one. This is the ratio estimator of the diet of the sample, not the mean of
#' the compositions of individual stomachs, and the two answer different
#' questions. Weight shares are shares of the measured weight: a record without
#' a weight adds nothing (see the coverage columns of [dv_summary()]). The share
#' of records depends on how the data were recorded (one row per prey item, or
#' one row per taxon with a count), so compare it only between data recorded
#' the same way.
#'
#' @param tree A `dietview_tree` (or a data.frame from [dv_build_tree()]).
#' @param rank Rank to extract, by its display label or column name,
#'   case-insensitive (`"Class"`, `"class"` and `" CLASS "` are the same). An
#'   unknown rank is an error.
#' @return A data.frame: `label, value_item, value_occ, pct_occ, value_w, pct_w`.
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
#' tree <- dv_build_tree(prep$data, prep$ranks, weight_col = spec$weight)
#' dv_rank_table(tree, "Class")
#' @export
dv_rank_table <- function(tree, rank) {
  if (nrow(tree)) rank <- .dv_match_rank(rank, unique(as.character(tree$rank)))
  sub <- tree[tree$rank == rank,
              c("label", "value_item", "value_occ", "pct_occ", "value_w", "pct_w")]
  o <- if (nrow(sub) && all(is.na(sub$pct_occ))) -sub$pct_w else -sub$pct_occ
  sub[order(o), , drop = FALSE]
}

#' Build the diet tree from a prepared dataset, using the columns in its spec
#'
#' The one way vignettes, the dashboard and the Shiny app build a tree, so that
#' one spec always gives the same numbers. By default each record counts once
#' (shares of prey records), even when the spec declares a `count` column; ask
#' for `currency = "numbers"` to count individuals instead.
#'
#' @param prep A `dietview_prep`.
#' @param currency `"records"` (each record counts once) or `"numbers"` (each
#'   record counts its `count` column; needs `count` in the spec). Records with
#'   an empty count, such as unidentified material, contribute 0 to the numbers
#'   currency, with a warning.
#' @return A `dietview_tree`, as from [dv_build_tree()].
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
#' tree <- dv_tree(prep)                          # shares of prey records
#' dv_rank_table(tree, "Class")
#' # %N from prey_count; records without a count are left out, with a warning
#' tree_n <- suppressWarnings(dv_tree(prep, currency = "numbers"))
#' @export
dv_tree <- function(prep, currency = c("records", "numbers")) {
  stopifnot(inherits(prep, "dietview_prep"))
  currency <- match.arg(currency)
  dv_build_tree(prep$data, prep$ranks, weight_col = prep$spec$weight,
                count_col = .dv_count_col(prep$spec, prep$data, currency),
                weight_type = prep$spec$weight_type %||% "mass")
}

# Internal: the count column to use for a currency ("records" -> NULL), with
# the checks shared by dv_tree(), dv_export_dashboard() and run_dietview().
.dv_count_col <- function(spec, data, currency = "records") {
  if (currency != "numbers") return(NULL)
  cc <- spec$count
  if (is.null(cc)) stop("currency = 'numbers' needs `count` in the spec.", call. = FALSE)
  if (!cc %in% names(data))
    stop("currency = 'numbers' but the count column `", cc, "` is not in the data.",
         call. = FALSE)
  v <- .dv_as_num(data[[cc]])
  if (any(is.na(v)))
    warning(sum(is.na(v)), " record(s) have no count and contribute 0 to the ",
            "numbers currency; unidentified material usually has no count, so ",
            "it will not appear in this view.", call. = FALSE)
  cc
}

# Internal: labels of the weight views for each weight_type.
.dv_wlabels <- function(type = "mass") {
  switch(type %||% "mass",
    reads = list(title = "Reads (% of all reads)", value = "Reads",
                 share = "Read share at this rank", home = "reads (% of all reads)",
                 digits = 0L, mode = "Reads (% of all reads)"),
    rra = list(title = "Relative read abundance (mean RRA over samples)",
               value = "Summed sample proportions", share = "Mean RRA at this rank",
               home = "relative read abundance (mean RRA over samples)",
               digits = 2L, mode = "Relative read abundance (RRA)"),
    proportion = list(title = "Diet proportion (as supplied, share of summed proportions)",
                      value = "Summed sample proportions",
                      share = "Share of the supplied proportions at this rank",
                      home = "supplied diet proportions (share of the summed sample proportions)",
                      digits = 2L, mode = "Diet proportion (as supplied)"),
    volume = list(title = "Volume (% of total volume)", value = "Volume",
                  share = "Volume share at this rank", home = "volume (% of total volume)",
                  digits = 1L, mode = "Volume (% of total volume)"),
    estimated = list(title = "Estimated contribution (mixing model, not observed prey)",
                     value = "Summed estimated contributions",
                     share = "Share of the estimated contributions at this rank",
                     home = "diet contributions estimated upstream (not observed prey)",
                     digits = 2L, mode = "Estimated contribution (not observed prey)"),
    list(title = "Weight (% of total weight)", value = "Weight",
         share = "Weight share at this rank", home = "weight (% of total weight)",
         digits = 1L, mode = "Weight (% of total weight)"))
}
