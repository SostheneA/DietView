# ---- Predator-prey relationships ---------------------------------------------
# dv_foodweb(): predator x prey shares at one rank, in every currency
# dv_overlap(): diet overlap (Schoener, Pianka) between predators or strata
# dv_size_diet(): diet composition by predator size class, as a table or a figure
# dv_iri(): %IRI and %PSIRI, the composite indices of the diet literature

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
  miss <- setdiff(groups, names(d))
  if (length(miss)) stop("column(s) not found in the data: ",
                         paste(miss, collapse = ", "), call. = FALSE)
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
  sum0 <- function(v) { v <- v[keep]; tapply(ifelse(is.na(v), 0, v), cell, sum) }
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
  tot <- function(v) stats::ave(v, tb$.key, FUN = sum)
  pct <- function(v) { s <- tot(v); ifelse(s > 0, 100 * v / s, NA_real_) }
  tb$pct_fo      <- 100 * tb$n_stomachs / tb$n_total
  tb$pct_records <- pct(tb$n_records)
  tb$pct_number  <- if (attr(tb, "has")[["number"]]) pct(tb$number) else NA_real_
  tb$pct_weight  <- if (attr(tb, "has")[["weight"]]) pct(tb$weight) else NA_real_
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
#'
#' Four currencies are given side by side, each with its own denominator:
#' `pct_fo` is the share of the predator's stomachs holding the prey (frequency
#' of occurrence, over stomachs with records; it does not sum to 100),
#' `pct_records` the share of its prey records, `pct_number` the share of its
#' prey individuals (needs `count` in the spec) and `pct_weight` the share of
#' its prey weight (needs `weight`). The last three sum to 100 within a
#' predator.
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
#'   predator did not eat the prey).
#' @param currency For `format = "matrix"`: `"weight"` (default), `"records"`,
#'   `"number"` or `"fo"`.
#' @return With `format = "long"`, a data.frame with the predator column, the
#'   `by` column(s), `taxon`, `n_stomachs` (stomachs holding the prey),
#'   `n_total` (stomachs of the predator), `n_records`, `number`, `weight`,
#'   `pct_fo`, `pct_records`, `pct_number` and `pct_weight`, sorted by predator
#'   and decreasing weight (or records). With `format = "matrix"`, a numeric
#'   matrix whose row names are the predators (with the `by` levels after
#'   `" | "`), and with the number of stomachs of each row in the attribute
#'   `"n_stomachs"`.
#' @seealso [dv_overlap()] for the diet overlap between the rows of this table,
#'   [dv_size_diet()] for the diet by size class, [dv_iri()] for %IRI and %PSIRI.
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
  format <- match.arg(format); currency <- match.arg(currency)
  pcol <- prep$spec$predator
  tb <- .dv_pp_shares(.dv_pp_table(prep, rank, c(pcol, by), include_na))
  if (format == "matrix") {
    col <- .dv_pp_currency(currency, tb)
    rows <- gsub("\r", " | ", tb$.key, fixed = TRUE)
    m <- tapply(tb[[col]], list(rows, tb$taxon), sum)
    m[is.na(m)] <- 0
    storage.mode(m) <- "double"
    n_st <- tapply(tb$n_total, rows, `[`, 1)
    attr(m, "n_stomachs") <- n_st[rownames(m)]
    return(m)
  }
  ord_col <- if (attr(tb, "has")[["weight"]]) "pct_weight" else "pct_records"
  tb <- tb[order(tb$.key, -tb[[ord_col]], tb$taxon), , drop = FALSE]
  out <- tb[, c(pcol, by, "taxon", "n_stomachs", "n_total", "n_records", "number",
                "weight", "pct_fo", "pct_records", "pct_number", "pct_weight")]
  if (!attr(tb, "has")[["number"]]) out$number <- NA_real_
  if (!attr(tb, "has")[["weight"]]) out$weight <- NA_real_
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
#' overlap. Overlap depends on the rank: at class level most fish predators
#' overlap; at species level few do. Report the rank with the index.
#'
#' @inheritParams dv_foodweb
#' @param group Column(s) defining the diets to compare. Default: the predator
#'   column. With several columns, each combination is one diet (for example
#'   `c("predator_common", "period")`).
#' @param currency `"weight"` (default), `"records"` or `"number"`: the shares
#'   compared. Frequency of occurrence is not a share of the diet and is not
#'   accepted.
#' @param index `"schoener"` (default) or `"pianka"`.
#' @param min_stomachs Groups with fewer stomachs are left out (default 1).
#' @return A symmetric matrix of overlaps with 1 on the diagonal, the group
#'   labels as row and column names (combined with `" | "`), and the number of
#'   stomachs of each group in the attribute `"n_stomachs"`.
#' @references Schoener, T. W. (1970). Nonlinear parameters of
#'   niche-overlap. *Ecology*, 51, 408-418.
#'   Pianka, E. R. (1973). The structure of lizard communities. *Annual Review
#'   of Ecology and Systematics*, 4, 53-74.
#'   Wallace, R. K. (1981). An assessment of diet-overlap indexes. *Transactions
#'   of the American Fisheries Society*, 110, 72-76.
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
#' @export
dv_overlap <- function(prep, rank = "family", group = NULL,
                       currency = c("weight", "records", "number"),
                       index = c("schoener", "pianka"),
                       include_na = FALSE, min_stomachs = 1) {
  currency <- match.arg(currency); index <- match.arg(index)
  if (is.null(group)) group <- prep$spec$predator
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
  if (k < 2L) stop("Fewer than two groups to compare.", call. = FALSE)
  o <- matrix(1, k, k, dimnames = list(g, g))
  for (a in seq_len(k - 1L)) for (b in (a + 1L):k) {
    pa <- m[a, ]; pb <- m[b, ]
    v <- if (index == "schoener") 1 - 0.5 * sum(abs(pa - pb))
         else sum(pa * pb) / sqrt(sum(pa^2) * sum(pb^2))
    o[a, b] <- o[b, a] <- v
  }
  n_st <- tapply(tb$n_total, rows, `[`, 1)
  attr(o, "n_stomachs") <- n_st[g]
  attr(o, "index") <- index; attr(o, "rank") <- attr(tb, "rank")
  o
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
#' so each bar sums to 100. Each bar is labelled with its number of stomachs:
#' read classes with few stomachs with care.
#'
#' @inheritParams dv_foodweb
#' @param size The size column, for example `"size_bin"` or `"size_class"`.
#' @param currency `"weight"` (default), `"records"` or `"number"`.
#' @param top Number of prey kept in the figure (default 8).
#' @param plot `TRUE` (default) for a plotly figure, `FALSE` for the table.
#' @param colors Optional label-keyed palette (as from [dv_palette()]).
#'   Default: [dv_palette()] of every taxon label of `prep`, the colors of the
#'   sunburst and the dashboard.
#' @return With `plot = FALSE`, the long table of [dv_foodweb()] with `by =
#'   size`, the size column as a factor in size order. With `plot = TRUE`, a
#'   plotly figure.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' cod <- dat[dat$predator_common == "Atlantic cod", ]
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
  currency <- match.arg(currency)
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
  a0$v[is.na(a0$v)] <- 0
  agg <- stats::aggregate(v ~ prey + .pred + .size, data = a0, FUN = sum)
  nst <- unique(data.frame(.pred = as.character(tb[[pcol]]), .size = as.character(tb[[size]]),
                           n = tb$n_total, stringsAsFactors = FALSE))
  # default: the palette of every label of the prepared data, as in the
  # sunburst and the dashboard, so a prey keeps its color across figures
  if (is.null(colors))
    colors <- dv_palette(.dv_fill_na(unlist(prep$data[prep$ranks], use.names = FALSE)))
  colors["Other prey"] <- "#BDBDBD"; colors["NA"] <- "#FFFFFF"
  stack <- c(rev(keep), "Other prey", "NA")
  stack <- stack[stack %in% agg$prey]
  ylab <- switch(currency, weight = "Share of prey weight (%)",
                 records = "Share of prey records (%)", number = "Share of prey individuals (%)")
  preds <- unique(as.character(tb[[pcol]]))
  panels <- lapply(seq_along(preds), function(ip) {
    p <- preds[ip]
    a <- agg[agg$.pred == p, , drop = FALSE]
    n <- nst[nst$.pred == p, , drop = FALSE]
    xl <- levels(tb[[size]])[levels(tb[[size]]) %in% as.character(n$.size)]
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

#' Index of relative importance (%IRI) and prey-specific %PSIRI
#'
#' The composite importance indices of the diet literature, by predator (and
#' optionally by covariate), at one rank.
#'
#' * %IRI (Pinkas et al. 1971; Cortés 1997): IRI = %FO x (%N + %W) for each
#'   prey, then expressed as a percentage of the sum of IRI over prey.
#' * %PSIRI (Brown et al. 2012): %PSIRI = FO x (%PN + %PW) / 2, with FO the
#'   proportion of stomachs holding the prey, and %PN and %PW its prey-specific
#'   abundances: the mean, over the stomachs holding the prey, of its share of
#'   the numbers and of the weight of each stomach. %PSIRI sums to 100 over prey
#'   and, unlike %IRI, is additive across ranks.
#'
#' Both indices mix currencies (occurrence, numbers, weight) that measure
#' different things, and both inherit their biases: numbers favour small prey
#' eaten in large numbers, weight favours large prey and slowly digested
#' remains. They are given because reviewers and older studies ask for them;
#' report the three currencies next to them ([dv_foodweb()] gives them).
#'
#' Unidentified material is kept as an `"NA"` prey by default, as everywhere in
#' DietView. Without a `count` column in the spec, numbers are prey records
#' (each record counts one). Records with no count or no weight contribute 0 to
#' that currency. A stomach with no count (or no weight) for any of its prey
#' still counts among the stomachs holding each of its prey, with a share of 0,
#' so %PSIRI then sums to less than 100: the attribute `"psiri_sum"` gives the
#' sum by group, and a warning names the groups below 99. A group with no
#' weight at all gets `NA` for %PW and %IRI, with a warning.
#'
#' @inheritParams dv_foodweb
#' @param rank The rank of the prey (default `"species"`, the usual resolution
#'   of these indices; coarser ranks give fewer, larger categories).
#' @return A data.frame with the predator column, the `by` column(s), `taxon`,
#'   `pct_n`, `pct_w`, `pct_fo`, `iri`, `pct_iri`, `pn`, `pw` and `pct_psiri`,
#'   sorted by decreasing %IRI within each group.
#' @references Pinkas, L., Oliphant, M. S., & Iverson, I. L. K. (1971). Food
#'   habits of albacore, bluefin tuna, and bonito in California waters. *Fish
#'   Bulletin*, 152, 1-105.
#'   Cortés, E. (1997). A critical review of methods of studying fish feeding
#'   based on analysis of stomach contents. *Canadian Journal of Fisheries and
#'   Aquatic Sciences*, 54, 726-738.
#'   Brown, S. C., Bizzarro, J. J., Cailliet, G. M., & Ebert, D. A. (2012).
#'   Breaking with tradition: redefining measures for diet description with a
#'   case study of the Aleutian skate *Bathyraja aleutica*. *Environmental
#'   Biology of Fishes*, 95, 3-20.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' dat <- dat[dat$predator_common == "White hake", ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count")
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' ir <- dv_iri(prep, rank = "family")
#' head(ir[, c("taxon", "pct_fo", "pct_n", "pct_w", "pct_iri", "pct_psiri")])
#' @export
dv_iri <- function(prep, rank = "species", by = NULL, include_na = TRUE) {
  stopifnot(inherits(prep, "dietview_prep"))
  pcol <- prep$spec$predator
  wcol <- prep$spec$weight; ccol <- prep$spec$count
  d <- prep$data
  if (is.null(wcol) || !wcol %in% names(d))
    stop("dv_iri() needs `weight` in the spec.", call. = FALSE)
  groups <- c(pcol, by)
  tb <- .dv_pp_shares(.dv_pp_table(prep, rank, groups, include_na))
  has_n <- attr(tb, "has")[["number"]]
  if (!has_n) {
    message("No `count` in the spec: numbers are prey records.")
    tb$number <- tb$n_records; tb$pct_number <- tb$pct_records
  }
  no_w <- unique(tb$.key[is.na(tb$pct_weight)])
  if (length(no_w))
    warning(length(no_w), " group(s) have no prey weight: their %IRI and %PW are NA ",
            "(e.g. ", paste(utils::head(gsub("\r", " | ", no_w, fixed = TRUE), 3),
                            collapse = ", "), ").", call. = FALSE)
  tb$iri <- tb$pct_fo * (tb$pct_number + tb$pct_weight)
  tb$pct_iri <- 100 * tb$iri / stats::ave(tb$iri, tb$.key, FUN = function(v) sum(v, na.rm = TRUE))

  # prey-specific abundances, stomach by stomach
  rank <- attr(tb, "rank")
  sid <- as.character(d[[prep$spec$stomach]])
  key <- do.call(paste, c(lapply(groups, function(g) as.character(d[[g]])), sep = "\r"))
  lab <- .dv_taxon_label(d, prep$ranks, rank)
  if (isTRUE(include_na)) lab[is.na(lab) | lab == ""] <- "NA"
  keep <- !is.na(lab) & key %in% tb$.key
  n <- if (has_n) .dv_as_num(d[[ccol]]) else rep(1, nrow(d))
  w <- .dv_as_num(d[[wcol]])
  n[is.na(n)] <- 0; w[is.na(w)] <- 0
  st <- data.frame(key = key[keep], sid = sid[keep], taxon = lab[keep],
                   n = n[keep], w = w[keep], stringsAsFactors = FALSE)
  st <- stats::aggregate(cbind(n, w) ~ key + sid + taxon, data = st, FUN = sum)
  st$n_st <- stats::ave(st$n, st$key, st$sid, FUN = sum)
  st$w_st <- stats::ave(st$w, st$key, st$sid, FUN = sum)
  st$pn <- ifelse(st$n_st > 0, 100 * st$n / st$n_st, NA_real_)
  st$pw <- ifelse(st$w_st > 0, 100 * st$w / st$w_st, NA_real_)
  cell <- paste(st$key, st$taxon, sep = "\t")
  # mean over the stomachs holding the prey (stomachs without numbers or
  # weight are left out of that mean, and count as 0 in the sum)
  holds <- tapply(st$sid, cell, function(z) length(unique(z)))
  pn <- tapply(st$pn, cell, function(v) sum(v, na.rm = TRUE)) / holds
  pw <- tapply(st$pw, cell, function(v) sum(v, na.rm = TRUE)) / holds
  tcell <- paste(tb$.key, tb$taxon, sep = "\t")
  tb$pn <- as.numeric(pn[tcell]); tb$pw <- as.numeric(pw[tcell])
  tb$pct_psiri <- (tb$pct_fo / 100) * (tb$pn + tb$pw) / 2

  tb <- tb[order(tb$.key, -tb$pct_iri, tb$taxon), , drop = FALSE]
  out <- data.frame(tb[groups], taxon = tb$taxon,
                    pct_n = tb$pct_number, pct_w = tb$pct_weight, pct_fo = tb$pct_fo,
                    iri = tb$iri, pct_iri = tb$pct_iri, pn = tb$pn, pw = tb$pw,
                    pct_psiri = tb$pct_psiri, stringsAsFactors = FALSE, check.names = FALSE)
  rownames(out) <- NULL
  ps <- tapply(tb$pct_psiri, gsub("\r", " | ", tb$.key, fixed = TRUE), sum)
  short <- ps[!is.na(ps) & ps < 99]
  if (length(short))
    warning(length(short), " group(s) have a %PSIRI summing to less than 99 (lowest: ",
            names(short)[which.min(short)], ", ", round(min(short), 1), "): ",
            "some stomachs have no count or no weight for any of their prey. ",
            "See attr(, \"psiri_sum\").", call. = FALSE)
  attr(out, "psiri_sum") <- ps
  attr(out, "rank") <- rank
  out
}
