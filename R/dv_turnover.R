# Lot C: reorganisation of predator-prey links and robustness to the rank -----

# Internal: the predator-prey links of each network (level of `by`) in one
# data set: a data.frame with .net, predator, prey, fo (in %), and the
# stomachs of each predator in each network.
.dv_links <- function(d, stomach, pred, min_fo) {
  a <- .dv_agg(d, stomach, has_n = FALSE, has_w = FALSE)
  if (is.null(a)) return(NULL)
  parts <- strsplit(a$.key, "\r", fixed = TRUE)
  out <- data.frame(.net = vapply(parts, `[`, character(1), 2L),
                    predator = vapply(parts, `[`, character(1), 1L),
                    prey = a$taxon, fo = 100 * a$n_stomachs / a$n_total,
                    n_total = a$n_total, stringsAsFactors = FALSE)
  out[out$fo > 0 & out$fo >= min_fo, , drop = FALSE]
}

# Internal: Poisot et al. (2012) decomposition between two link sets, with
# the Sorensen-type dissimilarity (b + c) / (2a + b + c) used by betalink.
.dv_beta_pair <- function(la, lb) {
  sor <- function(x, y) {
    a <- length(intersect(x, y)); b <- length(setdiff(x, y)); c <- length(setdiff(y, x))
    if (a + b + c == 0) NA_real_ else (b + c) / (2 * a + b + c)
  }
  ka <- paste(la$predator, la$prey, sep = "\t"); kb <- paste(lb$predator, lb$prey, sep = "\t")
  sp_a <- unique(c(la$predator, la$prey)); sp_b <- unique(c(lb$predator, lb$prey))
  shared_sp <- intersect(sp_a, sp_b)
  os_a <- ka[la$predator %in% shared_sp & la$prey %in% shared_sp]
  os_b <- kb[lb$predator %in% shared_sp & lb$prey %in% shared_sp]
  wn <- sor(ka, kb); os <- sor(os_a, os_b)
  c(beta_s = sor(sp_a, sp_b), beta_wn = wn, beta_os = os,
    beta_st = if (is.na(wn) || is.na(os)) NA_real_ else wn - os,
    n_links_a = length(ka), n_links_b = length(kb),
    links_shared = length(intersect(ka, kb)),
    links_lost = length(setdiff(ka, kb)), links_gained = length(setdiff(kb, ka)),
    links_rewired = length(setdiff(os_a, os_b)) + length(setdiff(os_b, os_a)))
}

#' Reorganisation of predator-prey links between periods, areas or groups
#'
#' Do predators eat the same prey from one period (or area, season...) to the
#' next? `dv_turnover()` builds one predator-prey network per level of `by`
#' (a link when a predator's stomachs hold the prey, at `rank`) and compares
#' the networks two by two with the decomposition of Poisot et al. (2012):
#' \describe{
#'   \item{`beta_s`}{turnover of the species (predators and prey) themselves.}
#'   \item{`beta_wn`}{dissimilarity of the whole networks: the share of links
#'     that are not common to both, `(b + c) / (2a + b + c)`.}
#'   \item{`beta_os`}{dissimilarity of the links among the species present in
#'     both networks: *rewiring*, the same predators and prey linked
#'     differently.}
#'   \item{`beta_st`}{`beta_wn - beta_os`: the part due to species that appear
#'     or disappear.}
#' }
#' with the counts of links in each network, shared, lost, gained, and
#' rewired. The table of every link and its fate is in the attribute
#' `"links"`: `shared`, or `lost`/`gained` because a predator or prey is
#' absent from the other network (`species turnover`) or while both are
#' present (`rewiring`).
#'
#' A link is a presence in the stomachs, so rare prey make links as easily
#' as main prey: `min_fo` keeps only the links seen in at least that
#' percentage of the predator's stomachs. Networks sampled with fewer
#' stomachs have fewer links, which inflates the dissimilarity: compare
#' networks of similar effort, keep `min_stomachs` high, and use `ci = TRUE`
#' to see how much of the turnover the sampling alone can produce.
#'
#' These are descriptive measures of the networks as observed. A link not
#' seen in a period is a link not detected, which is not the same as a link
#' that no longer exists: "lost" and "gained" mean lost from and gained in
#' the observed stomachs.
#'
#' @inheritParams dv_composition
#' @param by Column whose levels define the networks (period, area...).
#' @param pairs `"consecutive"` (default: each level against the next, in the
#'   order of the factor levels or sorted), `"all"` pairs, or `"first"` (each
#'   level against the first).
#' @param min_fo Minimum %FO for a link (default 0: any occurrence).
#' @param min_stomachs Predators with fewer stomachs in a network are left out
#'   of that network (default 1).
#' @return A [dv_result]: `level_a`, `level_b`, `metric`, `estimate` (`lo`,
#'   `hi`), `n_stomachs_a`, `n_stomachs_b`; attribute `"links"`.
#' @references Poisot T., Canard E., Mouillot D., Mouquet N. & Gravel D.
#'   (2012) The dissimilarity of species interaction networks. Ecology Letters
#'   15: 1353-1361.
#' @seealso [dv_foodweb()] for the network of one level, [dv_overlap()] for
#'   the similarity of two diets.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count",
#'                 covariates = "period")
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' tu <- dv_turnover(prep, by = "period", rank = "family", min_stomachs = 30)
#' tu
#' links <- attr(tu, "links")
#' table(links$fate)
#' @export
dv_turnover <- function(prep, by, rank = "family", pairs = c("consecutive", "all", "first"),
                        min_fo = 0, include_na = FALSE, min_stomachs = 1, ci = FALSE,
                        n_boot = 999, conf = 0.95, seed = NULL, boot_unit = NULL) {
  stopifnot(inherits(prep, "dietview_prep"))
  pairs <- match.arg(pairs)
  if (missing(by) || length(by) != 1L) stop("`by` must name one column.", call. = FALSE)
  pred <- prep$spec$predator
  groups <- .dv_metric_groups(prep, by)
  rank <- .dv_match_rank(rank, prep$ranks)
  d0 <- .dv_with_keys(prep, rank, groups, include_na, extra = boot_unit)
  nt <- tapply(as.character(d0[[prep$spec$stomach]]), d0$.key, function(z) length(unique(z)))
  d0 <- d0[d0$.key %in% names(nt)[nt >= min_stomachs], , drop = FALSE]
  lv_all <- d0[[by]]
  levels_ <- if (is.factor(lv_all)) levels(droplevels(lv_all)) else sort(unique(as.character(lv_all)))
  if (length(levels_) < 2L) stop("`by` has fewer than two levels with data.", call. = FALSE)
  pr <- switch(pairs,
    consecutive = cbind(levels_[-length(levels_)], levels_[-1]),
    first = cbind(levels_[1], levels_[-1]),
    all = t(utils::combn(levels_, 2)))
  core <- function(d) {
    L <- .dv_links(d, prep$spec$stomach, pred, min_fo)
    if (is.null(L)) L <- data.frame(.net = character(0), predator = character(0),
                                    prey = character(0), fo = numeric(0))
    rows <- lapply(seq_len(nrow(pr)), function(i) {
      b <- .dv_beta_pair(L[L$.net == pr[i, 1], ], L[L$.net == pr[i, 2], ])
      data.frame(level_a = pr[i, 1], level_b = pr[i, 2],
                 pair = paste(pr[i, 1], pr[i, 2], sep = "\t"), metric = names(b),
                 estimate = as.numeric(b), stringsAsFactors = FALSE)
    })
    do.call(rbind, rows)
  }
  est <- core(d0)
  if (isTRUE(ci)) {
    b <- .dv_boot(d0, core, prep$spec$stomach, groups, n_boot, conf, seed, boot_unit,
                  keys = c("pair", "metric"))
    est$lo <- b$lo; est$hi <- b$hi; est$n_boot_ok <- b$n_boot_ok
  }
  ns <- tapply(as.character(d0[[prep$spec$stomach]]), as.character(d0[[by]]),
               function(z) length(unique(z)))
  est$n_stomachs_a <- as.integer(ns[est$level_a]); est$n_stomachs_b <- as.integer(ns[est$level_b])
  est$pair <- NULL

  # every link and its fate, for each pair
  L <- .dv_links(d0, prep$spec$stomach, pred, min_fo)
  if (is.null(L)) L <- data.frame(.net = character(0), predator = character(0),
                                  prey = character(0), fo = numeric(0))
  links <- do.call(rbind, lapply(seq_len(nrow(pr)), function(i) {
    la <- L[L$.net == pr[i, 1], ]; lb <- L[L$.net == pr[i, 2], ]
    ka <- paste(la$predator, la$prey, sep = "\t"); kb <- paste(lb$predator, lb$prey, sep = "\t")
    k <- union(ka, kb)
    sp_a <- unique(c(la$predator, la$prey)); sp_b <- unique(c(lb$predator, lb$prey))
    pp <- strsplit(k, "\t", fixed = TRUE)
    p1 <- vapply(pp, `[`, character(1), 1L); p2 <- vapply(pp, `[`, character(1), 2L)
    both_sp <- p1 %in% intersect(sp_a, sp_b) & p2 %in% intersect(sp_a, sp_b)
    fate <- ifelse(k %in% ka & k %in% kb, "shared",
                   paste0(ifelse(k %in% ka, "lost", "gained"), ": ",
                          ifelse(both_sp, "rewiring", "species turnover")))
    data.frame(level_a = pr[i, 1], level_b = pr[i, 2], predator = p1, prey = p2,
               fo_a = la$fo[match(k, ka)], fo_b = lb$fo[match(k, kb)], fate = fate,
               stringsAsFactors = FALSE)
  }))
  names(links)[names(links) == "predator"] <- pred
  res <- .dv_result(est, method = "Turnover of predator-prey links (beta diversity of interactions)",
                    reference = "Poisot et al. 2012",
                    denominator = paste("links = predator x prey at rank with %FO >", min_fo),
                    rank = rank, currency = "presence",
                    filters = c(if (!isTRUE(include_na)) "records not identified at rank left out",
                                if (min_stomachs > 1) paste("predators with >=", min_stomachs,
                                                            "stomachs per level")),
                    ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                                 100 * conf, n_boot, boot_unit %||% "stomach"),
                    seed = seed)
  attr(res, "links") <- links
  res
}

#' Does a result hold at another taxonomic rank?
#'
#' Prey are identified to different depths, so a diet result depends on the
#' rank at which it is computed. `dv_rank_sensitivity()` runs one DietView
#' metric at several ranks and stacks the results, with the coverage at each
#' rank, so that a change seen at family level can be checked at order and
#' class level, where more of the material is identified.
#'
#' @param prep A `dietview_prep`.
#' @param fun A DietView metric that returns a [dv_result] and takes `rank`:
#'   [dv_composition()], [dv_diversity()], [dv_accumulation()],
#'   [dv_turnover()], or [dv_overlap()] with `format = "long"`.
#' @param ranks Ranks to compare (default: class, order, family, genus,
#'   species, those present in `prep`).
#' @param ... Other arguments passed to `fun` (`by`, `currency`, `ci`...).
#' @return A [dv_result]: the rows of `fun` at every rank, with a `rank`
#'   column first.
#' @seealso [dv_resolution()] for how deep the prey are identified.
#' @examples
#' phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
#' dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
#' dat <- dat[dat$predator_common %in% c("Atlantic cod", "White hake"), ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g", count = "prey_count",
#'                 covariates = "period")
#' prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' rs <- dv_rank_sensitivity(prep, dv_diversity, ranks = c("class", "order", "family"))
#' rs[rs$metric == "levins_std", ]
#' dv_rank_sensitivity(prep, dv_overlap, ranks = c("class", "family"),
#'                     group = c("predator_common", "period"), format = "long")
#' @export
dv_rank_sensitivity <- function(prep, fun, ranks = c("class", "order", "family", "genus",
                                                     "species"), ...) {
  stopifnot(inherits(prep, "dietview_prep"), is.function(fun))
  ranks <- ranks[tolower(ranks) %in% tolower(prep$ranks)]
  if (!length(ranks)) stop("None of `ranks` is a rank of `prep`.", call. = FALSE)
  res <- lapply(ranks, function(r) {
    x <- fun(prep, rank = r, ...)
    if (!inherits(x, "dv_result"))
      stop("`fun` must return a dv_result (for dv_overlap(), use format = \"long\").",
           call. = FALSE)
    list(df = cbind(rank = r, .dv_unclass(x), stringsAsFactors = FALSE), prov = dv_provenance(x))
  })
  out <- do.call(rbind, lapply(res, `[[`, "df"))
  p <- res[[1]]$prov
  .dv_result(out, method = paste(p$method, "- across ranks"), reference = p$reference,
             denominator = p$denominator, rank = paste(ranks, collapse = ", "),
             currency = p$currency, filters = p$filters, ci = p$ci, seed = p$seed)
}
