# Lot E: food consumption from stomach contents -------------------------------

#' Daily food consumption from stomach contents
#'
#' Estimates how much food a predator eats per day from the mass of its
#' stomach contents and the rate at which the stomach empties, and splits that
#' ration among the prey. Two models:
#' \describe{
#'   \item{`"eggers"`}{Eggers (1977): `C24 = 24 R S`, with `S` the stomach
#'     content (g) and `R` the hourly evacuation rate. It assumes that feeding
#'     is spread over the day, so that the mean content of stomachs sampled
#'     at any time of day stands for the daily mean. Computed stomach by
#'     stomach (so that `R` can depend on each stomach's temperature or
#'     predator size), then averaged.}
#'   \item{`"elliott_persson"`}{Elliott & Persson (1978): stomachs sampled
#'     at several times of a day. Between two sampling times `t` hours apart,
#'     with mean contents `S0` and `St`, the fish eat
#'     `Ct = (St - S0 exp(-R t)) R t / (1 - exp(-R t))`; the daily ration is
#'     the sum over the intervals, scaled to 24 h when the times do not cover
#'     a full day. `R` is the group's mean rate.}
#' }
#' Both assume exponential evacuation at rate `R` (h\eqn{^{-1}}). `R` usually
#' comes from a laboratory model such as `R = a exp(b T)` (Durbin et al. 1983),
#' sometimes with a term for predator size; give it as a function of the
#' per-stomach table (see `evacuation`).
#'
#' Every food record counts in `S`, identified at `rank` or not. Empty
#' stomachs (`prep$empty`) count with `S = 0`: if they were dropped before
#' the data reached DietView, the ration is overestimated, and a warning
#' says so. Stomachs with a missing prey weight are left out. With pooled
#' samples (`dv_spec(n_pooled = )`), a sample's content is divided by the
#' number of stomachs it holds and the means are weighted by it.
#'
#' The ration of each prey is the daily ration times the prey's share of the
#' stomach content mass of the group; the content not identified at `rank`
#' is one prey called `"not identified at <rank>"`, so the prey rations add up
#' to the daily ration. To turn a ration into the consumption of a
#' population, multiply it by the number of predators and the days of the
#' period, keeping in mind that the ration holds for the season, sizes and
#' places sampled.
#'
#' @inheritParams dv_composition
#' @param method `"eggers"` (default) or `"elliott_persson"`.
#' @param evacuation The hourly evacuation rate `R`: one number, or a
#'   function of the per-stomach table returning one rate per stomach. That
#'   table has the group columns, `content` (g), `predator_weight` (if given)
#'   and the covariates of the spec, e.g.
#'   `function(s) 0.004 * exp(0.115 * s$bottom_temp_c)`.
#' @param predator_weight Optional column with the predator's mass (g), for
#'   the ration as a percentage of body mass per day (`relative_ration`).
#'   Declare it in `covariates` so that empty stomachs keep it.
#' @param time For `"elliott_persson"`: the column with the hour of sampling
#'   (0-24). Stomachs are pooled by sampling time; round the hours to the
#'   sampling occasions first.
#' @param cycle For `"elliott_persson"`: if `TRUE` (default), the last
#'   sampling time is followed by the first one of the next day, closing the
#'   24 h cycle.
#' @return A [dv_result]: the group columns, `prey` (`NA` on the rows of the
#'   whole diet), `metric` (`n_individuals`, `pct_empty`, `mean_content`,
#'   `evacuation_rate`, `daily_ration`, `relative_ration`, `prey_ration`),
#'   `estimate` (`lo`, `hi`) and `n_stomachs`. Masses in grams of the
#'   `weight` column, rations per predator per day.
#' @references Eggers D.M. (1977) Factors in interpreting data obtained by
#'   diel sampling of fish stomachs. Journal of the Fisheries Research Board
#'   of Canada 34: 290-294.
#'
#'   Elliott J.M. & Persson L. (1978) The estimation of daily rates of food
#'   consumption for fish. Journal of Animal Ecology 47: 977-991.
#'
#'   Durbin E.G., Durbin A.G., Langton R.W. & Bowman R.E. (1983) Stomach
#'   contents of silver hake, Merluccius bilinearis, and Atlantic cod, Gadus
#'   morhua, and estimation of their daily rations. Fishery Bulletin 81:
#'   437-454.
#' @examples
#' d <- sgsl_diet[sgsl_diet$predator_common == "Atlantic cod" &
#'                sgsl_diet$item_type != "plants_algae", ]
#' spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
#'                 prey_id = "prey_aphia_id", prey_name = "prey_name",
#'                 weight = "prey_weight_g",
#'                 covariates = c("period", "bottom_temp_c", "weight_est_g"))
#' prep <- dv_prepare(d, spec, taxonomy = "table", lineage = sgsl_lineage,
#'                    verbose = FALSE)
#' # illustrative coefficients only: use the published model for your species
#' R <- function(s) 0.004 * exp(0.115 * s$bottom_temp_c)
#' cons <- suppressWarnings(
#'   dv_consumption(prep, evacuation = R, rank = "class", by = "period",
#'                  predator_weight = "weight_est_g"))
#' cons[is.na(cons$prey), ]
#' @export
dv_consumption <- function(prep, evacuation, method = c("eggers", "elliott_persson"),
                           rank = "family", by = NULL, predator_weight = NULL,
                           time = NULL, cycle = TRUE, min_stomachs = 1,
                           ci = FALSE, n_boot = 999, conf = 0.95, seed = NULL,
                           boot_unit = NULL) {
  stopifnot(inherits(prep, "dietview_prep"))
  method <- match.arg(method)
  spec <- prep$spec
  wcol <- spec$weight
  if (is.null(wcol) || !wcol %in% names(prep$data))
    stop("Consumption needs prey masses: declare `weight` in dv_spec().", call. = FALSE)
  if (!identical(spec$weight_type %||% "mass", "mass"))
    stop("Consumption needs prey masses; `weight` holds ", spec$weight_type, ".", call. = FALSE)
  if (missing(evacuation) || !(is.function(evacuation) ||
      (is.numeric(evacuation) && length(evacuation) == 1L && evacuation > 0)))
    stop("`evacuation` must be one rate > 0 (per hour) or a function of the ",
         "per-stomach table.", call. = FALSE)
  if (method == "elliott_persson" && (is.null(time) || !time %in% names(prep$data)))
    stop("method = 'elliott_persson' needs `time`, the column with the hour of sampling.",
         call. = FALSE)
  groups <- .dv_metric_groups(prep, by)
  rank <- .dv_match_rank(rank, prep$ranks)
  st <- spec$stomach
  stomach_cols <- unique(c(groups, st, predator_weight, time, spec$n_pooled,
                           intersect(spec$covariates, names(prep$data)), boot_unit))
  miss <- setdiff(stomach_cols, names(prep$data))
  if (length(miss)) stop("Column(s) not in the data: ", paste(miss, collapse = ", "),
                         call. = FALSE)

  # records with food
  d <- prep$data
  d$.lab <- .dv_taxon_label(d, prep$ranks, rank)
  d$.lab[is.na(d$.lab)] <- paste("not identified at", rank)
  d$.w <- .dv_as_num(d[[wcol]])
  d <- d[, c(stomach_cols, ".lab", ".w"), drop = FALSE]
  # empty stomachs: one row each, no prey, mass 0
  n_empty_in <- 0L
  if (!is.null(prep$empty) && nrow(prep$empty)) {
    e <- prep$empty
    lack <- setdiff(stomach_cols, names(e))
    if (length(lack))
      stop("Empty stomachs lack ", paste(lack, collapse = ", "), ": declare ",
           if (length(lack) > 1) "them" else "it", " in dv_spec(covariates = ).", call. = FALSE)
    e <- e[, stomach_cols, drop = FALSE]
    e$.lab <- NA_character_; e$.w <- 0
    n_empty_in <- nrow(e)
    d <- rbind(d, e)
  }
  ok <- rep(TRUE, nrow(d))
  for (g in groups) ok <- ok & !is.na(d[[g]]) & as.character(d[[g]]) != ""
  d <- d[ok, , drop = FALSE]
  sid <- as.character(d[[st]])
  bad_st <- unique(sid[is.na(d$.w)])
  if (length(bad_st)) {
    warning(length(bad_st), " ", .dv_unit(spec, if (length(bad_st) == 1) 1L else 2L),
            " with a missing prey weight left out.", call. = FALSE)
    d <- d[!sid %in% bad_st, , drop = FALSE]
  }
  if (!n_empty_in)
    warning("No empty stomachs in `prep`. If they were dropped before, the mean content ",
            "and the ration are overestimated; mark them with dv_prepare(empty = ).",
            call. = FALSE)
  d$.key <- do.call(paste, c(lapply(groups, function(g) as.character(d[[g]])), sep = "\r"))
  nt <- tapply(as.character(d[[st]]), d$.key, function(z) length(unique(z)))
  d <- d[d$.key %in% names(nt)[nt >= min_stomachs], , drop = FALSE]
  if (!nrow(d)) stop("No group has `min_stomachs` stomachs.", call. = FALSE)

  per_stomach <- function(dd) {
    s <- as.character(dd[[st]])
    first <- !duplicated(s)
    tab <- dd[first, setdiff(stomach_cols, character(0)), drop = FALSE]
    tab$.key <- dd$.key[first]
    cont <- tapply(dd$.w, factor(s, levels = s[first]), sum)
    np <- if (!is.null(spec$n_pooled)) {
      v <- .dv_as_num(tab[[spec$n_pooled]]); v[is.na(v)] <- 1; v } else rep(1, nrow(tab))
    tab$content <- as.numeric(cont) / np
    tab$.np <- np
    if (!is.null(predator_weight)) tab$predator_weight <- .dv_as_num(tab[[predator_weight]])
    tab$.empty <- as.numeric(cont) == 0
    tab
  }
  rate_of <- function(tab) {
    r <- if (is.function(evacuation)) evacuation(tab) else rep(evacuation, nrow(tab))
    r <- as.numeric(r)
    if (length(r) == 1L) r <- rep(r, nrow(tab))
    if (length(r) != nrow(tab))
      stop("`evacuation` must return one rate per stomach.", call. = FALSE)
    if (any(r <= 0, na.rm = TRUE)) stop("`evacuation` gave rates <= 0.", call. = FALSE)
    r
  }
  wmean <- function(x, w) { ok <- !is.na(x); if (!any(ok)) NA_real_ else sum(x[ok] * w[ok]) / sum(w[ok]) }
  ep_ration <- function(tab) {
    tt <- .dv_as_num(tab[[time]])
    ok <- !is.na(tt)
    if (any(tt[ok] < 0 | tt[ok] > 24))
      stop("`time` must be hours between 0 and 24.", call. = FALSE)
    tab <- tab[ok, , drop = FALSE]; tt <- tt[ok]
    S <- tapply(seq_len(nrow(tab)), tt, function(i) wmean(tab$content[i], tab$.np[i]))
    times <- as.numeric(names(S)); S <- as.numeric(S)
    if (length(times) < 2) return(NA_real_)
    R <- wmean(tab$.R, tab$.np)
    t0 <- times; t1 <- c(times[-1], if (cycle) times[1] + 24)
    S0 <- S; S1 <- c(S[-1], if (cycle) S[1])
    if (!cycle) { t0 <- t0[-length(t0)]; S0 <- S0[-length(S0)] }
    dt <- t1 - t0
    Ct <- (S1 - S0 * exp(-R * dt)) * R * dt / (1 - exp(-R * dt))
    sum(Ct) * 24 / sum(dt)
  }
  core <- function(dd) {
    tab <- per_stomach(dd)
    tab$.R <- rate_of(tab)
    # prey mass shares per group
    pm <- dd[!is.na(dd$.lab), , drop = FALSE]
    out <- lapply(sort(unique(tab$.key)), function(k) {
      tk <- tab[tab$.key == k, , drop = FALSE]
      ration <- if (method == "eggers") wmean(24 * tk$.R * tk$content, tk$.np) else ep_ration(tk)
      rel <- if (!is.null(predator_weight)) {
        if (method == "eggers")
          100 * wmean(24 * tk$.R * tk$content / tk$predator_weight, tk$.np)
        else 100 * ration / wmean(tk$predator_weight, tk$.np)
      } else NULL
      m <- c(n_individuals = sum(tk$.np), pct_empty = 100 * wmean(as.numeric(tk$.empty), tk$.np),
             mean_content = wmean(tk$content, tk$.np), evacuation_rate = wmean(tk$.R, tk$.np),
             daily_ration = ration, relative_ration = rel)
      top <- data.frame(.key = k, prey = NA_character_, metric = names(m),
                        estimate = as.numeric(m), stringsAsFactors = FALSE)
      pk <- pm[pm$.key == k, , drop = FALSE]
      if (nrow(pk) && sum(pk$.w) > 0) {
        sh <- tapply(pk$.w, pk$.lab, sum); sh <- sh / sum(sh)
        top <- rbind(top, data.frame(.key = k, prey = names(sh), metric = "prey_ration",
                                     estimate = as.numeric(sh) * ration,
                                     stringsAsFactors = FALSE))
      }
      top
    })
    do.call(rbind, out)
  }
  est <- core(d)
  if (isTRUE(ci)) {
    b <- .dv_boot(d, core, st, groups, n_boot, conf, seed, boot_unit,
                  keys = c(".key", "prey", "metric"), fill = 0)
    est$lo <- b$lo; est$hi <- b$hi; est$n_boot_ok <- b$n_boot_ok
    est[est$metric == "n_individuals", c("lo", "hi")] <- NA_real_
  }
  est$n_stomachs <- as.integer(nt[est$.key])
  est <- .dv_expand_key(est, groups)
  .dv_result(est,
             method = if (method == "eggers") "Daily ration, Eggers (1977)"
                      else "Daily ration, Elliott & Persson (1978)",
             reference = if (method == "eggers") "Eggers 1977" else "Elliott & Persson 1978",
             denominator = paste("all stomachs of the group, empty ones with content 0;",
                                 "prey rations: shares of the content mass at rank"),
             rank = rank, currency = "weight",
             filters = c(if (length(bad_st)) paste(length(bad_st), "stomachs with a missing prey weight left out"),
                         if (min_stomachs > 1) paste("groups with >=", min_stomachs, "stomachs")),
             ci = if (isTRUE(ci)) sprintf("%g%% bootstrap percentile interval, %d replicates, unit: %s",
                                          100 * conf, n_boot, boot_unit %||% "stomach"),
             seed = seed)
}
