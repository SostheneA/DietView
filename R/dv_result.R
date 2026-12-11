# Common contract for DietView metrics -----------------------------------------
#
# Every metric added in 0.2.0 returns a `dv_result`: a data.frame with the
# group columns, `metric`, `estimate`, optional `lo`/`hi`, `n_stomachs` and
# `coverage`, plus attributes saying how it was computed. The bootstrap engine
# below gives every metric the same confidence intervals.

#' DietView results
#'
#' The metrics of DietView return a `dv_result`: a data.frame with one row per
#' group and metric, and a record of how it was computed. The columns are the
#' group columns (the predator and any `by` column), `metric`, `estimate`,
#' `lo` and `hi` (with `ci = TRUE`), `n_stomachs` (the stomachs behind the
#' estimate) and `coverage` (the percentage of the group's material identified
#' at the rank used: its records for most metrics, its shares in the chosen
#' currency for [dv_overlap()]; when it applies). The attributes `method`,
#' `reference`, `denominator`,
#' `rank`, `currency`, `filters`, `ci`, `seed` and `version` say how it was
#' obtained; they are printed in a header and can be read with
#' [dv_provenance()].
#'
#' The intervals are percentile bootstrap intervals: the stomachs (or the
#' `boot_unit`) are resampled within each group and the metric recomputed.
#' They describe sampling variation between stomachs, not the bias of an
#' estimator. In simulations with known diets, 95% intervals covered the
#' true value in about 90-95% of samples of 150 stomachs, less for the
#' dominant and the rarest prey and for indices that are biased in small
#' samples (Shannon, Schoener); they are a guide, not an exact test.
#'
#' A `dv_result` is a data.frame: it can be filtered, merged, written to CSV
#' or passed to ggplot2 as it is.
#'
#' @param x A `dv_result`.
#' @param ... Passed to the data.frame print method.
#' @return `print()` returns `x` invisibly; `dv_provenance()` returns a named
#'   list.
#' @name dv_result
NULL

# Internal: build a dv_result.
.dv_result <- function(df, method, reference = NULL, denominator = NULL,
                       rank = NULL, currency = NULL, filters = NULL,
                       ci = NULL, seed = NULL) {
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  rownames(df) <- NULL
  attr(df, "method")      <- method
  attr(df, "reference")   <- reference
  attr(df, "denominator") <- denominator
  attr(df, "rank")        <- rank
  attr(df, "currency")    <- currency
  attr(df, "filters")     <- filters
  attr(df, "ci")          <- ci
  attr(df, "seed")        <- seed
  attr(df, "version")     <- as.character(utils::packageVersion("DietView"))
  class(df) <- c("dv_result", "data.frame")
  df
}

#' @rdname dv_result
#' @export
print.dv_result <- function(x, ...) {
  a <- dv_provenance(x)
  head <- paste0("<dv_result> ", a$method %||% "")
  bits <- c(if (!is.null(a$rank)) paste("rank:", a$rank),
            if (!is.null(a$currency)) paste("currency:", a$currency),
            if (!is.null(a$ci)) a$ci,
            if (!is.null(a$denominator)) paste("denominator:", a$denominator))
  cat(head, "\n", sep = "")
  if (length(bits)) cat("  ", paste(bits, collapse = " | "), "\n", sep = "")
  if (length(a$filters)) cat("  filters: ", paste(a$filters, collapse = "; "), "\n", sep = "")
  if (!is.null(a$reference)) cat("  ref: ", a$reference, "\n", sep = "")
  df <- .dv_unclass(x)
  num <- vapply(df, is.double, logical(1))
  df[num] <- lapply(df[num], function(v) signif(v, 4))
  print(df, ...)
  invisible(x)
}

.dv_unclass <- function(x) {
  class(x) <- "data.frame"
  for (a in c("method", "reference", "denominator", "rank", "currency", "filters",
              "ci", "seed", "version")) attr(x, a) <- NULL
  x
}

#' @rdname dv_result
#' @export
dv_provenance <- function(x) {
  keys <- c("method", "reference", "denominator", "rank", "currency", "filters",
            "ci", "seed", "version")
  stats::setNames(lapply(keys, function(k) attr(x, k)), keys)
}

#' @export
`[.dv_result` <- function(x, ...) {
  a <- dv_provenance(x)
  out <- NextMethod()
  if (is.data.frame(out)) {
    for (k in names(a)) attr(out, k) <- a[[k]]
    class(out) <- c("dv_result", "data.frame")
  }
  out
}

# Internal: the unit that is resampled. By default the stomach; with
# `boot_unit` a coarser unit (a set, a haul) that holds several stomachs, for
# a cluster bootstrap. Each unit must sit in one group.
.dv_boot_units <- function(d, stomach, groups, boot_unit) {
  unit <- if (is.null(boot_unit)) as.character(d[[stomach]]) else {
    if (!boot_unit %in% names(d))
      stop("`boot_unit` column `", boot_unit, "` is not in the data.", call. = FALSE)
    as.character(d[[boot_unit]])
  }
  if (anyNA(unit) || any(!nzchar(trimws(unit)))) stop("Resampling units must not be missing or blank.", call. = FALSE)
  gkey <- if (length(groups)) do.call(paste, c(lapply(d[groups], as.character), sep = "\r"))
          else rep("", nrow(d))
  spread <- tapply(gkey, unit, function(z) length(unique(z)))
  if (any(spread > 1L))
    stop("Some resampling units (`", boot_unit %||% stomach, "`) fall in more than one ",
         "group; a unit must belong to one group.", call. = FALSE)
  list(unit = unit, gkey = gkey)
}

# Internal: bootstrap engine shared by every metric.
#
# `d` is the record table; `stat` a function(d) returning a data.frame with
# the group columns, `metric` and `estimate` (the same rows for every
# replicate, or fewer: missing rows count as NA). Units are drawn with
# replacement within each group and given new ids, so that a stomach drawn
# twice counts twice. Returns the point estimates with `lo` and `hi`
# (percentile intervals) and `n_boot_ok`, the replicates that gave a value.
.dv_boot <- function(d, stat, stomach, groups = character(0), n_boot = 999,
                     conf = 0.95, seed = NULL, boot_unit = NULL,
                     keys = NULL, fill = NA_real_) {
  if (!is.numeric(n_boot) || length(n_boot) != 1L || !is.finite(n_boot) || n_boot != floor(n_boot) || n_boot < 10)
    stop("`n_boot` must be a number >= 10.", call. = FALSE)
  if (!is.numeric(conf) || length(conf) != 1L || !is.finite(conf) || conf <= 0 || conf >= 1)
    stop("`conf` must be in (0, 1).", call. = FALSE)
  est <- stat(d)
  # `keys`: the columns that identify a row of the result (default: the
  # groups and the metric). `fill`: the value of a row absent from a replicate
  # (0 for a prey share: a prey missing from the draw has a share of 0).
  keycols <- keys %||% c(groups, "metric")
  key <- function(t) do.call(paste, c(lapply(t[keycols], as.character), sep = "\r"))
  if (is.null(est) || !nrow(est)) stop("No estimable result for bootstrap.", call. = FALSE)
  k0 <- key(est)
  u <- .dv_boot_units(d, stomach, groups, boot_unit)
  rows_by_unit <- split(seq_len(nrow(d)), u$unit)
  units_by_group <- split(names(rows_by_unit),
                          u$gkey[vapply(rows_by_unit, `[`, 1L, FUN.VALUE = integer(1))])
  if (!is.null(seed)) {
    old <- if (exists(".Random.seed", envir = globalenv())) get(".Random.seed", envir = globalenv())
    on.exit(if (is.null(old)) rm(".Random.seed", envir = globalenv())
            else assign(".Random.seed", old, envir = globalenv()), add = TRUE)
    set.seed(seed)
  }
  draws <- matrix(NA_real_, length(k0), n_boot)
  for (b in seq_len(n_boot)) {
    pick <- unlist(lapply(units_by_group, function(us) us[sample.int(length(us), length(us), TRUE)]),
                   use.names = FALSE)
    idx <- rows_by_unit[pick]
    rep_id <- rep(seq_along(pick), lengths(idx))
    ii <- unlist(idx, use.names = FALSE)
    # column-wise subset: faster than `[.data.frame`, which makes the
    # duplicated row names unique
    db <- structure(lapply(d, `[`, ii), names = names(d), class = "data.frame",
                    row.names = .set_row_names(length(ii)))
    db[[stomach]] <- paste(db[[stomach]], rep_id, sep = "#")
    if (!is.null(boot_unit)) db[[boot_unit]] <- paste(db[[boot_unit]], rep_id, sep = "#")
    sb <- stat(db)
    if (is.null(sb) || !nrow(sb)) next
    idx_match <- match(k0, key(sb))
    v <- sb$estimate[idx_match]
    v[is.na(idx_match)] <- fill
    v[!is.finite(v)] <- NA_real_
    draws[, b] <- v
  }
  a <- (1 - conf) / 2
  est$lo <- apply(draws, 1, function(v) if (all(is.na(v))) NA_real_
                  else stats::quantile(v, a, na.rm = TRUE, names = FALSE))
  est$hi <- apply(draws, 1, function(v) if (all(is.na(v))) NA_real_
                  else stats::quantile(v, 1 - a, na.rm = TRUE, names = FALSE))
  est$n_boot_ok <- rowSums(!is.na(draws))
  est
}
