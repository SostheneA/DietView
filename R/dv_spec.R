#' Declare how your columns map to DietView's roles
#'
#' DietView never hard-codes column names. You describe your long table once
#' with `dv_spec()`, then pass the spec to every other function. One row of the
#' table must be one prey record in a stomach.
#'
#' @param predator   Column with the predator name/species.
#' @param stomach    Column with the stomach identifier (unit of occurrence).
#'   It must be unique across the whole table, not only within a predator.
#' @param prey_name  Column with the prey latin name (used if `prey_id` is missing).
#' @param prey_id    Column with the WoRMS AphiaID of the prey (preferred key).
#' @param weight     Column with prey weight (for the weight currency). Optional.
#' @param count      Column with the number of prey individuals. Optional. It is
#'   used only when an output is asked for the numbers currency
#'   (`currency = "numbers"` in [dv_tree()], [dv_export_dashboard()] and
#'   [run_dietview()]); otherwise each record counts once.
#' @param digestion  Column with the digestion level (enables digestion
#'   diagnostics). Optional.
#' @param covariates Character vector of covariate columns to allow as strata
#'   (e.g. `c("period", "year", "size_class")`).
#' @param ranks      Taxonomic ranks to display, coarse to fine. Defaults to the
#'   seven flagship ranks kingdom..species. If your table already carries these
#'   columns, keep the default; otherwise they are filled by [dv_prepare()].
#' @param predator_latin Optional column with the predator Latin name, shown
#'   in italics under the common name on the cards of [dv_export_dashboard()].
#' @param weight_type What the `weight` column measures:
#'   \itemize{
#'     \item `"mass"` (default): prey mass; the weight views show %W;
#'     \item `"reads"`: sequence reads (DNA metabarcoding); the weight views
#'       show the pooled share of all reads;
#'     \item `"rra"`: sequence reads, turned into relative read abundance by
#'       [dv_prepare()]: the reads of each sample (the `stomach` column) are
#'       divided by the sample total, so every sample weighs the same and the
#'       weight share at a rank is the mean RRA over samples (Deagle et al.
#'       2019, Molecular Ecology 28: 391-406). The raw reads are kept and the
#'       proportions are added as a new column;
#'     \item `"proportion"`: diet proportions computed by the user and taken
#'       as they are, never rescaled: for example the authors' own combination
#'       of two DNA markers, or proportions from which non-prey were removed.
#'       [dv_prepare()] only checks them: every value must lie in \[0, 1\],
#'       and the proportions of one sample should not sum to more than 1 (a
#'       warning lists the samples that do, beyond a rounding tolerance of
#'       0.001). The weight share at a rank is
#'       the share of the summed proportions, which is the mean proportion
#'       over samples when each sample sums to 1. Say how they were made with
#'       `merge_note`.
#'     \item `"volume"`: prey volume (ml by displacement, or points of a
#'       fullness scale). The share is reported as %V (`pct_volume`) and IRI
#'       keeps its original volumetric form (Pinkas et al. 1971);
#'     \item `"estimated"`: diet contributions estimated upstream, typically
#'       by a stable-isotope or fatty-acid mixing model (one row per consumer,
#'       or per group, and source, with its contribution in \[0, 1\];
#'       `stomach` is then the consumer or group). They are estimates, not
#'       prey observed in a gut. Mixing models (MixSIAR, QFASA) give every
#'       source a contribution above 0, down to 1e-11 or less, so whether a
#'       source is "present" would depend on an arbitrary threshold. Results
#'       built on presence are therefore not computed (%FO, %records, IRI, %PSIRI, richness, accumulation,
#'       turnover, Jaccard overlap, unweighted network metrics). Shares,
#'       diversity, overlap and weighted network metrics remain. Contributions
#'       must be complete and sum to 1 per unit (tolerance 0.001). Mixing models are not part of DietView, and their
#'       uncertainty is not carried over: keep it in extra columns;
#'   }
#'   With reads or proportions, `stomach` is still the sampling unit (a
#'   stomach, a scat, a pellet, a sample); `count` and `digestion` are usually
#'   absent.
#' @param unit_label What one `stomach` is, for messages, the dashboard and
#'   the Shiny app: `"stomach"` (default), `"scat"`, `"pellet"`, `"sample"`...
#'   Give one word, or `c(singular, plural)` when the plural is not formed
#'   with an "s". Argument and column names (`stomachs =`, `min_stomachs`,
#'   `n_stomachs`) do not change.
#' @param merge_note Optional sentence saying how the weights were obtained,
#'   e.g. `"16S and COI combined; salmonids split by COI (Thomas et al.
#'   2022)"`. It is printed with the prepared data, written at the top of the
#'   dashboard of [dv_export_dashboard()] and kept by the script of the Shiny app,
#'   so a reader knows where the shares come from.
#'
#' @param prey_size Optional column with the size of each prey item (length
#'   or mass, one value per record; for a record of several prey, their mean
#'   size). Used by [dv_prey_size()]. Values must be > 0; NA means not
#'   measured.
#' @param prey_stage Optional column with the life stage of the prey (egg,
#'   larva, juvenile, adult...). `dv_composition(by_stage = TRUE)` then splits
#'   each prey taxon by stage.
#' @param n_pooled Optional column giving how many individual stomachs one
#'   `stomach` holds, for surveys that pool the stomachs of several fish of a
#'   set or length class into one sample (1 for a single stomach). The value
#'   must be a whole number >= 1, the same on every record of a sample (a
#'   value that changes within a sample is an error: correct the data).
#'   DietView keeps the pool as its sampling unit: %FO is then the percentage
#'   of samples, not of individual stomachs, because a prey found in a pool
#'   says nothing of how many of its stomachs held it. [dv_summary()] reports
#'   `n_individuals` (the stomachs the samples hold), and the weight and count
#'   shares are not affected.
#' @return An object of class `dietview_spec`.
#' @examples
#' # the column roles of the public ICES data (see ?ices_diet)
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
#' spec$ranks
#' @export
dv_spec <- function(predator, stomach,
                    prey_name = NULL, prey_id = NULL,
                    weight = NULL, count = NULL, digestion = NULL,
                    covariates = character(0),
                    ranks = c("kingdom", "phylum", "class", "order",
                              "family", "genus", "species"),
                    predator_latin = NULL,
                    weight_type = c("mass", "reads", "rra", "proportion", "volume",
                                    "estimated"),
                    unit_label = "stomach", merge_note = NULL,
                    n_pooled = NULL, prey_size = NULL, prey_stage = NULL) {
  for (a in c("prey_size", "prey_stage")) {
    v <- get(a)
    if (!is.null(v) && (!is.character(v) || length(v) != 1L || is.na(v) || !nzchar(v)))
      stop("`", a, "` must name one column.", call. = FALSE)
  }
  if (!is.character(ranks) || !length(ranks) || anyNA(ranks) || !all(nzchar(trimws(ranks))))
    stop("`ranks` must be a character vector of rank column names.", call. = FALSE)
  if (anyDuplicated(tolower(trimws(ranks))))
    stop("`ranks` must be unique: duplicated name(s) ", paste(unique(ranks[duplicated(tolower(trimws(ranks)))]),
         collapse = ", "), "; each rank is one column.", call. = FALSE)
  # the role columns must be distinct: one column cannot be the stomach and the predator
  roles <- c(predator = predator, stomach = stomach, prey_name = prey_name, prey_id = prey_id,
             weight = weight, count = count, digestion = digestion)
  if (anyDuplicated(roles))
    stop("One column has two roles in the spec: ", paste(unique(roles[duplicated(roles)]),
         collapse = ", "), ".", call. = FALSE)
  if (is.null(prey_name) && is.null(prey_id)) {
    stop("Provide at least one of `prey_name` or `prey_id`.", call. = FALSE)
  }
  weight_type <- match.arg(weight_type)
  if (!is.character(unit_label) || !length(unit_label) %in% 1:2 ||
      anyNA(unit_label) || !all(nzchar(unit_label)))
    stop("`unit_label` must be one word, or c(singular, plural).", call. = FALSE)
  if (!is.null(merge_note) && (!is.character(merge_note) || length(merge_note) != 1L ||
                               is.na(merge_note) || !nzchar(trimws(merge_note))))
    stop("`merge_note` must be one sentence (a single string).", call. = FALSE)
  if (weight_type != "mass" && is.null(weight))
    stop("weight_type = '", weight_type, "' needs the `weight` column (",
         switch(weight_type, proportion = "the proportions", volume = "the volumes",
                estimated = "the estimated contributions", "the reads"), ").",
         call. = FALSE)
  structure(
    list(predator = predator, stomach = stomach,
         prey_name = prey_name, prey_id = prey_id,
         weight = weight, count = count, digestion = digestion,
         covariates = covariates, ranks = ranks,
         predator_latin = predator_latin, weight_type = weight_type,
         unit_label = unit_label, merge_note = merge_note,
         n_pooled = n_pooled, prey_size = prey_size, prey_stage = prey_stage),
    class = "dietview_spec"
  )
}

#' Check a long diet table against a spec before any work is done
#'
#' Stops on problems DietView cannot work around (a declared column is missing,
#' there is no prey key, a weight is negative) and warns about the ones that
#' change what the figures mean (prey keys that are not AphiaIDs, records with no
#' prey key, weights that are not numbers) and stops on stomach IDs shared between
#' predators, which would merge two stomachs. A covariate that changes within a
#' stomach is reported with a warning, not an error, because some covariates
#' describe the prey rather than the stomach.
#' It then prints a one-line description of the sample. It reports; it does not
#' repair.
#'
#' A missing weight or digestion column is not an error: it only disables the
#' weight views or the digestion diagnostic, and is reported as a message. A
#' weight or count column declared in the spec but absent from `data` is
#' dropped from the returned spec, with a warning, except when `weight_type`
#' is not `"mass"`: reads, proportions, volumes and estimated contributions
#' are the data themselves, so their absence is an error. Records without a
#' predator are an error too.
#'
#' @param data A data.frame, one row per prey record.
#' @param spec A `dietview_spec` from [dv_spec()].
#' @param strict_covariates If `TRUE` (default) a declared covariate missing from
#'   `data` is an error; if `FALSE` it is dropped from the spec with a warning.
#' @param quiet Suppress the summary and the informational messages (warnings
#'   and errors are never suppressed).
#' @return `data`, invisibly, with two attributes: `dv_spec` (the spec, minus any
#'   dropped covariates) and `dv_report` (a list of counts).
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
#' v <- dv_validate(dat, spec)
#' attr(v, "dv_report")
#' @export
dv_validate <- function(data, spec, strict_covariates = TRUE, quiet = FALSE) {
  stopifnot(inherits(spec, "dietview_spec"), is.data.frame(data))
  cols <- names(data); n <- nrow(data)

  miss_req <- setdiff(c(spec$predator, spec$stomach), cols)
  if (length(miss_req))
    stop("Missing required column(s): ", paste(miss_req, collapse = ", "), call. = FALSE)
  if (!any(c(spec$prey_id, spec$prey_name) %in% cols))
    stop("Neither the prey_id nor the prey_name column is in the data.", call. = FALSE)
  # A missing unit ID would silently disappear in a unit-by-taxon matrix.
  ids <- data[[spec$stomach]]
  if (anyNA(ids) || any(!nzchar(trimws(as.character(ids)))))
    stop("Sampling-unit column `", spec$stomach,
         "` contains missing or blank identifiers; assign a unique ID before preparation.",
         call. = FALSE)
  # a record without a predator belongs to no diet: every metric would drop it
  pr <- data[[spec$predator]]
  if (anyNA(pr) || any(!nzchar(trimws(as.character(pr)))))
    stop(sum(is.na(pr) | !nzchar(trimws(as.character(pr)))), " record(s) have no predator in `",
         spec$predator, "`. Fill it in, or remove those records.", call. = FALSE)

  cov_miss <- setdiff(spec$covariates, cols)
  if (length(cov_miss)) {
    msg <- paste("Declared covariate(s) absent from the data:", paste(cov_miss, collapse = ", "))
    if (isTRUE(strict_covariates)) stop(msg, call. = FALSE)
    warning(msg, "; they are dropped from the spec.", call. = FALSE)
    spec$covariates <- setdiff(spec$covariates, cov_miss)
  }

  # a declared weight or count column that is absent disables that view; it is
  # dropped from the spec so that no later step tries to read it. Reads,
  # proportions, volumes and estimated contributions are the data themselves:
  # without their column there is nothing to analyse.
  wt <- spec$weight_type %||% "mass"
  if (wt != "mass" && !is.null(spec$weight) && !spec$weight %in% cols)
    stop("weight_type = '", wt, "' but the `weight` column `", spec$weight,
         "` is not in the data.", call. = FALSE)
  for (opt in c("weight", "count")) {
    if (!is.null(spec[[opt]]) && !spec[[opt]] %in% cols) {
      warning("Declared ", opt, " column `", spec[[opt]], "` is absent from the ",
              "data; it is dropped from the spec.", call. = FALSE)
      spec[opt] <- list(NULL)
    }
  }

  # prey keys
  has_key <- rep(FALSE, n)
  if (!is.null(spec$prey_id) && spec$prey_id %in% cols) {
    raw <- data[[spec$prey_id]]
    id  <- suppressWarnings(as.numeric(as.character(raw)))
    bad <- !is.na(raw) & as.character(raw) != "" &
           (is.na(id) | id <= 0 | id != round(id))
    if (any(bad)) warning(sum(bad), " prey_id value(s) are not positive whole ",
                          "numbers (AphiaIDs); they are ignored and those records ",
                          "are matched by prey_name.", call. = FALSE)
    has_key <- has_key | (!is.na(id) & !bad)
  }
  if (!is.null(spec$prey_name) && spec$prey_name %in% cols) {
    nm <- trimws(as.character(data[[spec$prey_name]]))
    has_key <- has_key | (!is.na(nm) & nzchar(nm))
  }
  if (any(!has_key)) warning(sum(!has_key), " record(s) have no usable prey key ",
                             "and cannot be placed in any taxon.", call. = FALSE)

  # weight
  n_w_missing <- NA_integer_
  if (!is.null(spec$weight) && spec$weight %in% cols) {
    raw  <- data[[spec$weight]]
    w    <- suppressWarnings(as.numeric(as.character(raw)))
    junk <- !is.na(raw) & trimws(as.character(raw)) != "" & is.na(w)
    if (any(junk)) warning(sum(junk), " weight value(s) are not numbers; they are ",
                           "treated as not measured (NA).", call. = FALSE)
    if (any(w < 0, na.rm = TRUE))
      stop(sum(w < 0, na.rm = TRUE), " negative weight value(s).", call. = FALSE)
    if (any(is.infinite(w)))
      stop("Weight values must be finite or missing (NA).", call. = FALSE)
    n_w_missing <- sum(is.na(w))
  } else if (!quiet) {
    message("No weight column: weight-based views (%W) will be empty.")
  }

  # The 'numbers' currency represents individuals, not arbitrary scores.
  if (!is.null(spec$count) && spec$count %in% cols) {
    raw <- data[[spec$count]]
    cnt <- suppressWarnings(as.numeric(as.character(raw)))
    junk <- !is.na(raw) & nzchar(trimws(as.character(raw))) & is.na(cnt)
    if (any(junk))
      warning(sum(junk), " count value(s) are not numbers; they are treated as not ",
              "counted (NA).", call. = FALSE)
    if (any(cnt < 0, na.rm = TRUE))
      stop(sum(cnt < 0, na.rm = TRUE), " negative count value(s).", call. = FALSE)
    if (any(is.infinite(cnt)))
      stop("Count values must be finite or missing (NA).", call. = FALSE)
    zero <- !is.na(cnt) & cnt == 0
    if (any(zero))
      warning(sum(zero), " count value(s) are 0. A prey record holds at least ",
              "one individual: count an uncounted prey as 1.", call. = FALSE)
    fractional <- is.finite(cnt) & cnt != round(cnt)
    fractional[is.na(fractional)] <- FALSE
    if (any(fractional))
      warning(sum(fractional), " count value(s) are not whole numbers; ",
              "check whether they represent individual prey counts.", call. = FALSE)
  }

  # digestion
  if (!is.null(spec$digestion) && spec$digestion %in% cols) {
    k <- length(unique(stats::na.omit(data[[spec$digestion]])))
    if (k > 10) warning("The digestion column has ", k, " distinct values; a ",
                        "scoring scale usually has fewer than 10.", call. = FALSE)
  } else if (!quiet) {
    message("No digestion column: the digestion diagnostic is disabled (dv_resolution() still works).")
  }

  # stomach IDs must be unique across predators
  sp <- unique(data.frame(s = as.character(data[[spec$stomach]]),
                          p = as.character(data[[spec$predator]]),
                          stringsAsFactors = FALSE))
  shared <- unique(sp$s[duplicated(sp$s)])
  # an error, not a warning: matrices and frequencies of occurrence group by this
  # id, so two stomachs of different predators would become one
  if (length(shared))
    stop(length(shared), " ", .dv_unit(spec, 1L), " id(s) occur under more ",
         "than one predator (e.g. ", paste(utils::head(shared, 3), collapse = ", "),
         "). Build a unique id first, for example ",
         "`data$uid <- paste(data$", spec$predator, ", data$", spec$stomach,
         ", sep = \"_\")`, and declare it as `stomach`.", call. = FALSE)

  # covariates recorded once per stomach (year, area, predator length) should not
  # change within a stomach; a prey-level covariate legitimately does, so this is
  # a warning
  for (cv in intersect(spec$covariates, cols)) {
    v <- as.character(data[[cv]])
    k <- tapply(v, as.character(data[[spec$stomach]]),
                function(z) length(unique(z[!is.na(z)])))
    if (any(k > 1L, na.rm = TRUE))
      warning("Covariate `", cv, "` takes more than one value within ", sum(k > 1L, na.rm = TRUE),
              " ", .dv_unit(spec, 2L), ". If it describes the ", .dv_unit(spec, 1L),
              " or the predator, check the data.", call. = FALSE)
  }

  if (!is.null(spec$n_pooled)) {
    if (!spec$n_pooled %in% cols)
      stop("The `n_pooled` column `", spec$n_pooled, "` is not in `data`.", call. = FALSE)
    np <- .dv_as_num(data[[spec$n_pooled]])
    bad <- !is.na(np) & (np < 1 | np != round(np))
    if (any(bad))
      stop(sum(bad), " value(s) of `", spec$n_pooled, "` are not whole numbers >= 1.",
           call. = FALSE)
    kp <- tapply(np, as.character(data[[spec$stomach]]), function(z) length(unique(z[!is.na(z)])))
    if (any(kp > 1L, na.rm = TRUE))
      stop("`", spec$n_pooled, "` changes within ", sum(kp > 1L, na.rm = TRUE), " ",
           .dv_unit(spec, 2L), " (e.g. ", paste(utils::head(names(kp)[kp > 1L & !is.na(kp)], 3),
           collapse = ", "), "). It must be the same on every record of a sample: ",
           "correct the data, or split the sample.", call. = FALSE)
    if (anyNA(np))
      warning(sum(is.na(np)), " record(s) have no `", spec$n_pooled, "`; their samples ",
              "are counted as one stomach.", call. = FALSE)
  }

  if (!is.null(spec$prey_size)) {
    if (!spec$prey_size %in% cols)
      stop("The `prey_size` column `", spec$prey_size, "` is not in `data`.", call. = FALSE)
    ps <- .dv_as_num(data[[spec$prey_size]])
    nonnum <- is.na(ps) & !is.na(data[[spec$prey_size]]) & as.character(data[[spec$prey_size]]) != ""
    if (any(nonnum))
      warning(sum(nonnum), " value(s) of `", spec$prey_size, "` are not numbers; they are ",
              "treated as not measured.", call. = FALSE)
    if (any(ps <= 0, na.rm = TRUE))
      stop(sum(ps <= 0, na.rm = TRUE), " value(s) of `", spec$prey_size, "` are <= 0.",
           call. = FALSE)
  }
  if (!is.null(spec$prey_stage) && !spec$prey_stage %in% cols)
    stop("The `prey_stage` column `", spec$prey_stage, "` is not in `data`.", call. = FALSE)

  st <- table(as.character(data[[spec$stomach]]))
  report <- list(n_records = n, n_stomachs = length(st),
                 n_predators = length(unique(data[[spec$predator]])),
                 n_single_record_stomachs = sum(st == 1),
                 n_missing_weight = n_w_missing, n_no_prey_key = sum(!has_key))
  if (!quiet)
    message(sprintf("%d records from %d %s of %d predator(s); %d %s hold a single record; %s record(s) lack a weight.",
                    report$n_records, report$n_stomachs, .dv_unit(spec, 2L),
                    report$n_predators,
                    report$n_single_record_stomachs, .dv_unit(spec, 2L),
                    if (is.na(n_w_missing)) "n/a" else n_w_missing))
  attr(data, "dv_spec")   <- spec
  attr(data, "dv_report") <- report
  invisible(data)
}
