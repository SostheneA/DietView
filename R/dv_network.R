# Lot D: network structure, prey size and selectivity -------------------------

#' Structure of predator-prey networks
#'
#' Describes the predator-prey network of each level of `by` (or of the whole
#' data): a link joins a predator to a prey at `rank` when the predator's
#' stomachs hold it (with at least `min_fo` % frequency of occurrence). The
#' metrics are those of bipartite food webs (Bersier et al. 2002; Dormann et
#' al. 2009):
#' \describe{
#'   \item{`n_predators`, `n_prey`, `n_links`}{size of the network.}
#'   \item{`connectance`}{realised share of the possible links,
#'     `L / (P x R)`.}
#'   \item{`link_density`}{links per species, `L / (P + R)`.}
#'   \item{`generality`, `vulnerability`}{mean number of prey per predator,
#'     and of predators per prey.}
#'   \item{`generality_w`, `vulnerability_w`}{the same, weighted by the
#'     links (Bersier et al. 2002): the effective number of prey of a
#'     predator is `exp(H)` of its link weights, averaged over predators
#'     weighted by their total weight; likewise for the predators of a prey.
#'     With the default `weighting = "diet"`, every predator weighs the same
#'     in `generality_w` (see `weighting`).}
#' }
#' Node-level degrees are in the attribute `"nodes"`.
#'
#' Like every presence-based description, the number of links grows with the
#' number of stomachs: compare networks of similar effort and keep
#' `min_stomachs` high. With `ci = TRUE`, intervals are given for the
#' weighted metrics only: a bootstrap sample misses the rare links, so the
#' interval of a count (prey, links, and the metrics built on them) would sit
#' below the estimate and is left `NA`. To compare the counts of two networks,
#' check their sampling with [dv_accumulation()].
#'
#' @inheritParams dv_turnover
#' @param by Optional column whose levels define separate networks.
#' @param currency Shares used for the weighted metrics: `"weight"`,
#'   `"number"`, `"records"` or `"fo"`. Default: weight if present, otherwise
#'   counts, otherwise records.
#' @param weighting How the links are weighted for `generality_w` and
#'   `vulnerability_w`:
#'   \itemize{
#'     \item `"diet"` (default): each link is the prey's share of the
#'       predator's diet, so every predator's links sum to 1. A predator's
#'       weight does not depend on how many of its stomachs were sampled.
#'     \item `"pooled"`: each link is the currency summed over all stomachs
#'       (the web of `bipartite::networklevel()` built from raw totals). A
#'       predator with 1,000 stomachs then weighs 20 times more than one with
#'       50: the weights mix diet and sampling effort.
#'   }
#' @return A [dv_result]: the `by` column (if any), `metric`, `estimate`
#'   (`lo`, `hi`), `n_stomachs`; attribute `"nodes"` (node, role, degree).
#' @references Bersier L.-F., Banasek-Richter C. & Cattin M.-F. (2002)
#'   Quantitative descriptors of food-web matrices. Ecology 83: 2394-2407.
#'
#'   Dormann C.F., Fruend J., Bluethgen N. & Gruber B. (2009) Indices, graphs
#'   and null models: analyzing bipartite ecological networks. The Open
#'   Ecology Journal 2: 7-24.
#' @seealso [dv_foodweb()] for the links themselves, [dv_turnover()] to compare
#'   two networks.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", covariates = "period")
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' dv_network_metrics(prep, rank = "family", by = "period", min_stomachs = 30)
#' @export
dv_network_metrics <- function(prep, rank = "family", by = NULL, currency = NULL,
                               min_fo = 0, include_na = FALSE, min_stomachs = 1,
                               ci = FALSE, n_boot = 999, conf = 0.95, seed = NULL,
                               boot_unit = NULL, weighting = c("diet", "pooled")) {
  stopifnot(inherits(prep, "dietview_prep"))
  weighting <- match.arg(weighting)
  if (!is.null(by) && length(by) != 1L) stop("`by` must name one column.", call. = FALSE)
  pred <- prep$spec$predator
  groups <- .dv_metric_groups(prep, by)
  rank <- .dv_match_rank(rank, prep$ranks)
  currency <- .dv_pick_currency(prep, currency)
  d0 <- .dv_with_keys(prep, rank, groups, include_na, extra = boot_unit)
  nt <- tapply(as.character(d0[[prep$spec$stomach]]), d0$.key, function(z) length(unique(z)))
  d0 <- d0[d0$.key %in% names(nt)[nt >= min_stomachs], , drop = FALSE]
  if (!nrow(d0)) stop("No predator has `min_stomachs` stomachs.", call. = FALSE)
  has_n <- !is.null(d0$.n); has_w <- !is.null(d0$.w)
  col <- switch(currency, weight = "weight", number = "number", records = "n_records",
                fo = "n_stomachs")
  links_of <- function(d) {
    a <- .dv_agg(d, prep$spec$stomach, has_n, has_w)
    if (is.null(a)) return(NULL)
    parts <- strsplit(a$.key, "\r", fixed = TRUE)
    a$.net <- if (is.null(by)) "all" else vapply(parts, `[`, character(1), 2L)
    a$predator <- vapply(parts, `[`, character(1), 1L)
    a$fo <- 100 * a$n_stomachs / a$n_total
    a$w <- a[[col]]; a$w[is.na(a$w)] <- 0
    a <- a[a$fo > 0 & a$fo >= min_fo, , drop = FALSE]
    if (weighting == "diet" && nrow(a)) {
      # each predator's links as its diet shares: a predator sampled 1,000
      # times weighs no more than one sampled 50 times
      tot <- stats::ave(a$w, paste(a$.net, a$predator, sep = "\r"), FUN = sum)
      a$w <- ifelse(tot > 0, a$w / tot, 0)
    }
    a
  }
  eff <- function(v) { v <- v[v > 0]; if (!length(v)) return(NA_real_); p <- v / sum(v); exp(-sum(p * log(p))) }
  core <- function(d) {
    L <- links_of(d)
    nets <- if (is.null(by)) "all" else .dv_level_order(d[[by]])
    do.call(rbind, lapply(nets, function(nn) {
      l <- if (is.null(L)) NULL else L[L$.net == nn, , drop = FALSE]
      P <- length(unique(l$predator)); R <- length(unique(l$taxon)); K <- nrow(l)
      gen <- if (K) mean(tapply(l$taxon, l$predator, length)) else NA_real_
      vul <- if (K) mean(tapply(l$predator, l$taxon, length)) else NA_real_
      tw_p <- tapply(l$w, l$predator, sum); tw_r <- tapply(l$w, l$taxon, sum)
      # nodes with no weight in this currency (e.g. a prey only ever unweighed)
      # carry no weight in the mean, as in bipartite
      tw_p <- tw_p[tw_p > 0]; tw_r <- tw_r[tw_r > 0]
      gw <- if (K && length(tw_p)) sum(tw_p / sum(tw_p) *
              vapply(names(tw_p), function(p) eff(l$w[l$predator == p]), numeric(1))) else NA_real_
      vw <- if (K && length(tw_r)) sum(tw_r / sum(tw_r) *
              vapply(names(tw_r), function(r) eff(l$w[l$taxon == r]), numeric(1))) else NA_real_
      m <- c(n_predators = P, n_prey = R, n_links = K,
             connectance = if (P && R) K / (P * R) else NA_real_,
             link_density = if (P + R) K / (P + R) else NA_real_,
             generality = gen, vulnerability = vul,
             generality_w = gw, vulnerability_w = vw)
      data.frame(.net = nn, metric = names(m), estimate = as.numeric(m),
                 stringsAsFactors = FALSE)
    }))
  }
  est <- core(d0)
  if (isTRUE(ci)) {
    b <- .dv_boot(d0, core, prep$spec$stomach, groups, n_boot, conf, seed, boot_unit,
                  keys = c(".net", "metric"))
    est$lo <- b$lo; est$hi <- b$hi; est$n_boot_ok <- b$n_boot_ok
    cnt <- !est$metric %in% c("generality_w", "vulnerability_w")
    est$lo[cnt] <- NA_real_; est$hi[cnt] <- NA_real_
  }
  if (.dv_is_estimated(prep))   # links of a mixing model come from the fit: weighted metrics only
    est <- est[est$metric %in% c("n_predators", "n_prey", "generality_w", "vulnerability_w"), ,
               drop = FALSE]
  ns <- if (is.null(by)) c(all = length(unique(d0[[prep$spec$stomach]]))) else
    tapply(as.character(d0[[prep$spec$stomach]]), as.character(d0[[by]]),
           function(z) length(unique(z)))
  est$n_stomachs <- as.integer(ns[est$.net])
  if (!is.null(by)) names(est)[names(est) == ".net"] <- by else est$.net <- NULL
  L <- links_of(d0)
  if (is.null(L) || !nrow(L)) {
    warning("No predator-prey link is left (nothing identified at rank '", rank, "'",
            if (min_fo > 0) paste0(", or no link with %FO >= ", min_fo), "): the network is empty.",
            call. = FALSE)
    L <- NULL
  }
  nodes <- if (is.null(L)) NULL else rbind(
    stats::aggregate(list(degree = L$taxon), list(.net = L$.net, node = L$predator), length),
    stats::aggregate(list(degree = L$predator), list(.net = L$.net, node = L$taxon), length))
  if (!is.null(nodes)) {
    nodes$role <- rep(c("predator", "prey"),
                      c(length(unique(paste(L$.net, L$predator))),
                        length(unique(paste(L$.net, L$taxon)))))
    if (!is.null(by)) names(nodes)[names(nodes) == ".net"] <- by else nodes$.net <- NULL
  }
  res <- .dv_result(est, method = "Structure of the predator-prey network",
                    reference = "Bersier et al. 2002; Dormann et al. 2009",
                    denominator = paste0("links = predator x prey at rank with %FO ",
                                         if (min_fo > 0) paste(">=", min_fo) else "> 0",
                                         "; weights: ", .dv_currency_label(prep, currency), " (", weighting, ")"),
                    rank = rank, currency = .dv_currency_label(prep, currency),
                    filters = c(if (!isTRUE(include_na)) "records not identified at rank left out",
                                if (min_stomachs > 1) paste("predators with >=", min_stomachs,
                                                            "stomachs per level")),
                    ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                                 100 * conf, n_boot, boot_unit %||% .dv_unit(prep$spec, 1L)),
                    seed = seed)
  attr(res, "nodes") <- nodes
  res
}

#' Prey size against predator size
#'
#' How large are the prey a predator eats, relative to the predator? For each
#' predator (and each level of `by`), `dv_prey_size()` describes the prey
#' measured (`dv_spec(prey_size = )`) against the size of the predator that
#' ate them (`predator_size`):
#' \describe{
#'   \item{`n_measured`}{records with a prey size and a predator size. Each
#'     record counts once, whatever the number of prey it stands for (a
#'     record of 10 shrimps of mean length 2 cm is one value, 2 cm).}
#'   \item{`pct_measured`}{the percentage of the group's food records that
#'     are measured: what part of the diet the statistics describe.}
#'   \item{`prey_mean`, `prey_min`, `prey_q10`, `prey_q25`, `prey_q50`,
#'     `prey_q75`, `prey_q90`, `prey_max`}{the distribution of prey size.}
#'   \item{`ratio_q25`, `ratio_q50`, `ratio_q75`}{quartiles of the
#'     prey-to-predator size ratio (same units for both).}
#'   \item{`spearman`}{rank correlation between predator and prey size, as
#'     a description of the trend (no model is fitted).}
#' }
#' Each measured record counts once, whatever its count. The points are in the
#' attribute `"points"`, so that any model of the relationship (log-log,
#' quantile regression...) can be fitted to them outside DietView.
#' `n_stomachs` counts the stomachs with at least one measured prey.
#'
#' Prey size is often measured on part of the prey only (fish, large
#' crustaceans): the statistics describe the measured prey, not the whole
#' diet.
#'
#' @inheritParams dv_composition
#' @param predator_size Column with the predator size (length, mass...).
#'   DietView cannot check units: give prey and predator sizes in the same
#'   unit and dimension (two lengths in cm, not a length against a mass), or
#'   the ratios mean nothing.
#' @param rank Optional rank at which prey are named in `attr(, "points")`
#'   (default `NULL`: the finest name available). The statistics do not
#'   depend on it.
#' @param min_measured Groups with fewer measured prey are left out
#'   (default 10).
#' @param plot If `TRUE`, also draw prey size against predator size (plotly,
#'   log scales), returned in the attribute `"plot"`.
#' @return A [dv_result]: the group columns, `metric`, `estimate` (`lo`,
#'   `hi`), `n_stomachs`; attributes `"points"` and, with `plot = TRUE`,
#'   `"plot"`.
#' @references Scharf F.S., Juanes F. & Rountree R.A. (2000) Predator size -
#'   prey size relationships of marine fish predators: interspecific variation
#'   and effects of ontogeny and body size on trophic-niche breadth. Marine
#'   Ecology Progress Series 208: 229-248.
#' @seealso [dv_size_diet()] for the diet composition by predator size class.
#' @examples
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 prey_size = "prey_length_cm", covariates = "length_cm")
#' prep <- dv_prepare(ices_diet, spec, taxonomy = "table", lineage = ices_lineage,
#'                    verbose = FALSE)
#' dv_prey_size(prep, predator_size = "length_cm")
#' @export
dv_prey_size <- function(prep, predator_size, rank = NULL, by = NULL,
                         min_measured = 10, min_stomachs = 1, plot = FALSE,
                         ci = FALSE, n_boot = 999, conf = 0.95,
                         seed = NULL, boot_unit = NULL) {
  stopifnot(inherits(prep, "dietview_prep"))
  ps <- prep$spec$prey_size
  if (is.null(ps) || !ps %in% names(prep$data))
    stop("No prey size: declare it with dv_spec(prey_size = ).", call. = FALSE)
  if (missing(predator_size) || !predator_size %in% names(prep$data))
    stop("`predator_size` must name a column of the data.", call. = FALSE)
  groups <- .dv_metric_groups(prep, by)
  d <- prep$data
  if (!is.null(rank)) {
    rank <- .dv_match_rank(rank, prep$ranks)
    d$.lab <- .dv_taxon_label(d, prep$ranks, rank)
  } else d$.lab <- .dv_taxon_label(d, prep$ranks)
  d$.prey <- .dv_as_num(d[[ps]]); d$.pred <- .dv_as_num(d[[predator_size]])
  ing <- rep(TRUE, nrow(d))
  for (g in groups) ing <- ing & !is.na(d[[g]])
  nonfin <- ing & ((!is.na(d$.prey) & !is.finite(d$.prey)) | (!is.na(d$.pred) & !is.finite(d$.pred)))
  if (any(nonfin))
    warning(sum(nonfin), " record(s) with an infinite size are left out.", call. = FALSE)
  ok <- ing & is.finite(d$.prey) & d$.prey > 0 & is.finite(d$.pred) & d$.pred > 0
  if (!any(ok)) stop("No record has both a prey size and a predator size.", call. = FALSE)
  # share of the group's food records with both sizes: the coverage of the
  # measurements
  kall <- do.call(paste, c(lapply(groups, function(g) as.character(d[[g]][ing])), sep = "\r"))
  n_rec <- table(kall)
  keep <- unique(c(groups, prep$spec$stomach, boot_unit, ".lab", ".prey", ".pred"))
  miss <- setdiff(boot_unit, names(d))
  if (length(miss)) stop("Column(s) not in the data: ", miss, call. = FALSE)
  d0 <- d[ok, keep, drop = FALSE]
  d0$.key <- do.call(paste, c(lapply(groups, function(g) as.character(d0[[g]])), sep = "\r"))
  nt <- tapply(as.character(d0[[prep$spec$stomach]]), d0$.key, function(z) length(unique(z)))
  nm <- table(d0$.key)
  keepk <- intersect(names(nt)[nt >= min_stomachs], names(nm)[nm >= min_measured])
  if (!length(keepk))
    stop("No group has `min_measured` measured prey and `min_stomachs` stomachs.", call. = FALSE)
  d0 <- d0[d0$.key %in% keepk, , drop = FALSE]
  core <- function(dd) {
    do.call(rbind, lapply(sort(unique(dd$.key)), function(k) {
      x <- dd$.pred[dd$.key == k]; y <- dd$.prey[dd$.key == k]
      q <- function(v, p) stats::quantile(v, p, names = FALSE)
      r <- y / x
      m <- c(n_measured = length(y), pct_measured = 100 * length(y) / n_rec[[k]],
             prey_mean = mean(y), prey_min = min(y),
             prey_q10 = q(y, 0.10), prey_q25 = q(y, 0.25), prey_q50 = q(y, 0.5),
             prey_q75 = q(y, 0.75), prey_q90 = q(y, 0.90), prey_max = max(y),
             ratio_q25 = q(r, 0.25), ratio_q50 = q(r, 0.5), ratio_q75 = q(r, 0.75),
             spearman = if (length(y) >= 3 && length(unique(x)) > 1 && length(unique(y)) > 1)
               suppressWarnings(stats::cor(x, y, method = "spearman")) else NA_real_)
      data.frame(.key = k, metric = names(m), estimate = as.numeric(m), stringsAsFactors = FALSE)
    }))
  }
  est <- core(d0)
  if (isTRUE(ci)) {
    b <- .dv_boot(d0, core, prep$spec$stomach, groups, n_boot, conf, seed, boot_unit,
                  keys = c(".key", "metric"))
    est$lo <- b$lo; est$hi <- b$hi; est$n_boot_ok <- b$n_boot_ok
  }
  est$n_stomachs <- as.integer(nt[est$.key])
  est <- .dv_expand_key(est, groups)
  pts <- d0[c(groups, prep$spec$stomach, ".lab", ".pred", ".prey")]
  names(pts)[names(pts) %in% c(".lab", ".pred", ".prey")] <- c("prey", "predator_size", "prey_size")
  res <- .dv_result(est, method = "Prey size against predator size",
                    reference = "descriptive statistics; see Scharf et al. 2000",
                    denominator = "measured prey with a predator size",
                    rank = rank, currency = "size",
                    filters = c(paste("groups with >=", min_measured, "measured prey"),
                                if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs")),
                    ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                                 100 * conf, n_boot, boot_unit %||% .dv_unit(prep$spec, 1L)),
                    seed = seed)
  attr(res, "points") <- pts
  if (isTRUE(plot)) {
    g <- do.call(paste, c(lapply(groups, function(gc) as.character(pts[[gc]])), sep = " / "))
    pl <- plotly::plot_ly(x = pts$predator_size, y = pts$prey_size, color = g,
                          type = "scatter", mode = "markers",
                          text = pts$prey, marker = list(opacity = 0.6, size = 6))
    attr(res, "plot") <- plotly::layout(pl,
      xaxis = list(title = paste("Predator size (", predator_size, ")"), type = "log"),
      yaxis = list(title = paste("Prey size (", prep$spec$prey_size, ")"), type = "log"))
  }
  res
}

#' Prey selectivity: diet against what is available
#'
#' Compares the share of each prey in the diet (`r`) with its share in the
#' environment (`p`), given in a table of availability from an independent
#' survey (trawl, grab, plankton net...). Four indices:
#' \describe{
#'   \item{`ivlev`}{Ivlev's electivity, `(r - p) / (r + p)`, from -1 to 1.}
#'   \item{`jacobs`}{Jacobs' D, `(r - p) / (r + p - 2rp)`, from -1 to 1, less
#'     dependent on the prey's abundance than Ivlev's.}
#'   \item{`chesson`}{Chesson's alpha (Manly's standardised selection ratio),
#'     `(r / p) / sum(r / p)`; random feeding gives `1 / m` for `m` prey.}
#'   \item{`strauss`}{Strauss' linear index, `(r - p)`.}
#' }
#'
#' The indices compare two observed distributions; they do not by
#' themselves establish a preference. Stomach contents alone cannot give
#' selectivity: the availability must come from independent data supplied by
#' the user. Before reading the indices, check that the two tables match in
#' space (same area), time (same season), taxonomy (same rank, same names)
#' and quantity (abundance against counts, biomass against mass), and that
#' the survey catches the prey sizes the predator eats.
#'
#' Selectivity is only as good as the availability table: the survey must
#' sample the prey the predator can reach, at the same place and time, and
#' at the same rank. Only the prey present in the availability table are
#' compared, and both `r` and `p` are rescaled to them; the share of the
#' diet left out is reported as `diet_matched`. Prey absent from the diet
#' get a diet share of 0. A prey recorded in the stomachs but never measured
#' in `currency` (no weight or count) is not absent from the diet: its
#' indices are `NA`, with a warning, as in [dv_composition()].
#'
#' A group that ate none of the prey of the table gets `NA` for every index
#' (its diet shares over the table are undefined), not -1: absence from the
#' stomachs is not shown to be avoidance. A prey eaten but recorded with
#' availability 0 makes Chesson's alpha `NA` for that group. Bootstrap
#' intervals resample the stomachs only: they carry no uncertainty of the
#' availability table.
#'
#' @inheritParams dv_composition
#' @param availability A data.frame with a column named as `rank` (the prey
#'   taxon), a column `available` (abundance, biomass or proportion), and
#'   the `by` columns if availability differs between levels. `0` means the
#'   prey is known to be absent; `NA` means unknown, and the row is left out.
#'   Infinite or negative values are refused.
#' @param currency Diet share: `"weight"`, `"number"` or `"records"`.
#'   Default: weight if present, otherwise counts, otherwise records.
#' @return A [dv_result]: the group columns, `prey`, `metric`, `estimate`
#'   (`lo`, `hi`), `r`, `p`, `n_stomachs`, `diet_matched` (the % of the diet
#'   in `currency` that belongs to prey of the availability table).
#' @references Ivlev V.S. (1961) Experimental ecology of the feeding of
#'   fishes. Yale University Press.
#'
#'   Jacobs J. (1974) Quantitative measurement of food selection. Oecologia
#'   14: 413-417.
#'
#'   Chesson J. (1978) Measuring preference in selective predation. Ecology
#'   59: 211-215.
#'
#'   Strauss R.E. (1979) Reliability estimates for Ivlev's electivity index,
#'   the forage ratio, and a proposed linear index of food selection.
#'   Transactions of the American Fisheries Society 108: 344-352.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' dat <- dat[dat$predator_common == "Atlantic cod", ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g")
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' # an invented availability table, for the example only
#' avail <- data.frame(class = c("Malacostraca", "Teleostei", "Polychaeta", "Bivalvia"),
#'                     available = c(40, 20, 30, 10))
#' sel <- dv_selectivity(prep, avail, rank = "class")
#' sel[sel$metric == "jacobs", ]
#' @export
dv_selectivity <- function(prep, availability, rank = "family", by = NULL, currency = NULL,
                           min_stomachs = 1, ci = FALSE, n_boot = 999, conf = 0.95,
                           seed = NULL, boot_unit = NULL) {
  stopifnot(inherits(prep, "dietview_prep"))
  rank <- .dv_match_rank(rank, prep$ranks)
  groups <- .dv_metric_groups(prep, by)
  currency <- .dv_pick_currency(prep, currency)
  if (currency == "fo") stop("%FO is not a share of the diet: use weight, number or records.",
                             call. = FALSE)
  if (currency == "weight" && !(prep$spec$weight_type %||% "mass") %in% c("mass", "volume"))
    warning("The diet shares are ", prep$spec$weight_type, ", not prey mass: compare them only ",
            "with an availability measured in a comparable way.", call. = FALSE)
  if (!is.data.frame(availability) || !all(c(rank, "available") %in% names(availability)))
    stop("`availability` needs a `", rank, "` column and an `available` column.", call. = FALSE)
  miss_by <- setdiff(by, names(availability))
  av <- availability
  raw <- av$available
  av$available <- suppressWarnings(as.numeric(as.character(raw)))
  if (any(is.infinite(av$available)))
    stop("`available` has infinite values.", call. = FALSE)
  if (any(av$available < 0, na.rm = TRUE)) stop("`available` has negative values.", call. = FALSE)
  if (anyNA(av$available)) {
    message(sum(is.na(av$available)), " row(s) of `availability` have no value (unknown, ",
            "not zero) and are left out. Write 0 for a prey known to be absent.")
    av <- av[!is.na(av$available), , drop = FALSE]
  }
  av_by <- setdiff(intersect(by, names(av)), character(0))
  if (length(miss_by))
    message("Availability is the same for every level of: ", paste(miss_by, collapse = ", "))
  d0 <- .dv_with_keys(prep, rank, groups, include_na = FALSE, extra = boot_unit)
  nt <- tapply(as.character(d0[[prep$spec$stomach]]), d0$.key, function(z) length(unique(z)))
  d0 <- d0[d0$.key %in% names(nt)[nt >= min_stomachs], , drop = FALSE]
  has_n <- !is.null(d0$.n); has_w <- !is.null(d0$.w)
  col <- switch(currency, weight = "weight", number = "number", records = "n_records")
  gkeys <- unique(d0$.key)
  gcols <- .dv_key_cols(gkeys, groups)
  # availability per group key
  avail_for <- function(i) {
    sel <- rep(TRUE, nrow(av))
    for (b in av_by) sel <- sel & as.character(av[[b]]) == as.character(gcols[[b]][i])
    a <- av[sel, , drop = FALSE]
    if (!nrow(a)) return(numeric(0))
    tapply(a$available, as.character(a[[rank]]), sum)
  }
  AV <- stats::setNames(lapply(seq_along(gkeys), avail_for), gkeys)
  core <- function(d) {
    a <- .dv_agg(d, prep$spec$stomach, has_n, has_w)
    do.call(rbind, lapply(gkeys, function(k) {
      p <- AV[[k]]
      if (!length(p)) return(NULL)
      x <- if (is.null(a)) numeric(0) else stats::setNames(a[[col]][a$.key == k], a$taxon[a$.key == k])
      # a prey recorded but never measured in this currency is not a diet
      # share of 0: its indices are NA, not avoidance
      unmeasured <- names(x)[is.na(x)]
      x[is.na(x)] <- 0
      tot <- sum(x)
      r <- x[names(p)]; r[is.na(r)] <- 0
      matched <- if (tot > 0) 100 * sum(r) / tot else NA_real_
      if (sum(p) <= 0 || sum(r) <= 0) {
        # no diet among the prey of the table (or nothing available): the
        # shares, hence every index, are undefined, not avoidance
        r <- r * NA; pp <- p * NA
        m <- list(ivlev = r, jacobs = r, chesson = r, strauss = r)
      } else {
        r <- r / sum(r)
        pp <- p / sum(p)
        fr <- ifelse(pp > 0, r / pp, NA_real_)
        # Chesson's alpha needs every prey of the table to be available:
        # one eaten but recorded as absent makes it undefined
        ch <- if (any(pp == 0 & r > 0)) fr * NA else fr / sum(fr, na.rm = TRUE)
        m <- list(ivlev = ifelse(r + pp > 0, (r - pp) / (r + pp), NA_real_),
                  jacobs = ifelse(r + pp - 2 * r * pp > 0, (r - pp) / (r + pp - 2 * r * pp), NA_real_),
                  chesson = ch,
                  strauss = r - pp)
      }
      um <- names(p) %in% unmeasured
      if (any(um)) {
        m <- lapply(m, function(v) { v[um] <- NA_real_; v })
        r[um] <- NA_real_
      }
      do.call(rbind, lapply(names(m), function(nm)
        data.frame(.key = k, prey = names(p), metric = nm, estimate = as.numeric(m[[nm]]),
                   r = as.numeric(r), p = as.numeric(pp), diet_matched = matched,
                   stringsAsFactors = FALSE)))
    }))
  }
  no_av <- gkeys[lengths(AV) == 0L]
  if (length(no_av))
    warning(length(no_av), " group(s) have no row in `availability` and are left out: ",
            paste(utils::head(gsub("\r", " / ", no_av), 5), collapse = "; "), call. = FALSE)
  est <- core(d0)
  if (is.null(est) || !nrow(est) || all(is.na(est$estimate)))
    stop("No prey of the availability table matches the diet at this rank.", call. = FALSE)
  none <- names(which(tapply(is.na(est$r), est$.key, all)))
  unm <- unique(est$prey[is.na(est$r) & !est$.key %in% none])
  if (length(unm))
    warning("Prey recorded but never measured in this currency have NA indices, not ",
            "avoidance: ", paste(utils::head(unm, 5), collapse = ", "), call. = FALSE)
  if (length(none))
    warning(length(none), " group(s) ate none of the prey of the availability table: ",
            "their indices are NA, not avoidance: ",
            paste(utils::head(gsub("\r", " / ", none), 5), collapse = "; "), call. = FALSE)
  eaten0 <- unique(est$prey[!is.na(est$p) & est$p == 0 & est$r > 0])
  if (length(eaten0))
    warning("Prey eaten but recorded as unavailable (available = 0): ",
            paste(utils::head(eaten0, 5), collapse = ", "),
            ". Chesson's alpha is NA for their groups; check the survey.", call. = FALSE)
  if (isTRUE(ci)) {
    b <- .dv_boot(d0, function(d) core(d)[c(".key", "prey", "metric", "estimate")],
                  prep$spec$stomach, groups, n_boot, conf, seed, boot_unit,
                  keys = c(".key", "prey", "metric"))
    est$lo <- b$lo; est$hi <- b$hi; est$n_boot_ok <- b$n_boot_ok
  }
  est$n_stomachs <- as.integer(nt[est$.key])
  est <- .dv_expand_key(est, groups)
  low <- unique(est[!is.na(est$diet_matched) & est$diet_matched > 0 & est$diet_matched < 80,
                    groups, drop = FALSE])
  if (nrow(low))
    warning(nrow(low), " group(s) have less than 80% of their diet among the prey of the ",
            "availability table (see `diet_matched`).", call. = FALSE)
  .dv_result(est, method = "Prey selectivity (Ivlev, Jacobs, Chesson, Strauss)",
             reference = "Ivlev 1961; Jacobs 1974; Chesson 1978; Strauss 1979",
             denominator = paste("diet shares by", .dv_currency_label(prep, currency), "and availability, both over the prey of the availability table"),
             rank = rank, currency = .dv_currency_label(prep, currency),
             filters = if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs"),
             ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval (diet only), %d replicates, unit: %s",
                                          100 * conf, n_boot, boot_unit %||% .dv_unit(prep$spec, 1L)),
             seed = seed)
}
