# ---- Several methods, one diet ------------------------------------------------
# dv_filter_reads():     clean sequence reads before any summary (negative
#                       controls, host DNA, contaminants, shallow samples,
#                       low-abundance noise)
# dv_compare_methods(): compare two methods applied to the same sampling units
#                       (visual examination and DNA metabarcoding of the same
#                       stomachs, hard parts and DNA of the same scats, two
#                       DNA markers on the same extracts)

#' Clean sequence reads before summarizing a DNA diet
#'
#' A DNA metabarcoding table holds more than prey. The predator's own DNA,
#' the DNA of its parasites, of the prey of its prey, of fungi and of
#' laboratory or environmental contaminants are amplified alongside; some
#' samples are sequenced too shallowly to be trusted; very low read counts are
#' often sequencing or tag-switching noise. Every DNA diet study removes them
#' before computing frequency of occurrence or relative read abundance, and
#' the choices change the result: occurrence is sensitive to the read
#' threshold that defines a detection (Deagle et al. 2019), and commonly used
#' thresholds change the ecological interpretation (Littleford-Colquhoun et
#' al. 2022). `dv_filter_reads()` applies these steps to a long table of
#' reads, in a fixed and reported order, so the choices are explicit and can
#' be varied.
#'
#' The steps, in this order (each one only if asked):
#' \enumerate{
#'   \item **controls** - the records of the negative-control samples listed
#'     in `blanks` (extraction or PCR blanks) are set aside: they are not
#'     diet samples;
#'   \item **blanks** - for each taxon (`taxon` column), the largest read
#'     count it reached in any negative control (its total over the rows of
#'     that control, so several ASVs of one taxon in a blank add up) is
#'     subtracted from its reads
#'     in every sample, once per sample: when the taxon has several rows in a
#'     sample (several ASVs), the count is subtracted from their total and
#'     what is left is shared among the rows in proportion to their reads;
#'     records left with no reads are removed. This is the
#'     usual correction for contamination during extraction and PCR;
#'   \item **exclude** - records whose value in any of `match_cols` is one of
#'     `exclude` are removed (e.g. the predator's genus, `"Homo sapiens"`, a
#'     kingdom such as `"Fungi"`, a parasite phylum). Matching is exact and
#'     case-insensitive;
#'   \item **unresolved** - with `drop_unresolved = TRUE`, records with no name
#'     at all in `match_cols` are removed (unassigned sequences);
#'   \item **min_sample_reads** - samples whose remaining reads sum to fewer
#'     than `min_sample_reads` are removed whole (too shallow to describe a
#'     diet);
#'   \item **min_taxon_share** - taxa (`taxon` column) whose reads, pooled
#'     over all samples, are less than `min_taxon_share` of all remaining
#'     reads are removed everywhere (a dataset-wide filter, e.g. `0.001` for
#'     the 0.1 % used by Brown-Vuillemin et al. 2025);
#'   \item **min_reads** - records with fewer reads than `min_reads` are
#'     removed;
#'   \item **min_rra** - records whose share of their sample's remaining reads
#'     is below `min_rra` are removed (e.g. `0.01` for the common 1 %
#'     threshold).
#' }
#' `min_reads` and `min_rra` apply to each record (row). When one taxon has
#' several rows in a sample (several ASVs of one species), each row is tested
#' on its own reads: to apply the threshold to the taxon, sum its rows first
#' with [dv_wide_to_long()]`(collapse_by = )`. A missing read count is read as
#' 0, so the record is removed at the `min_reads` step.
#'
#' Exclusion and blank correction come before the thresholds, so the sample
#' depth and the per-sample shares are those of the prey reads, not of a
#' total inflated by host DNA or contaminants. Samples left without any record
#' disappear from the table; they are listed in the log.
#'
#' The reads are not rescaled: the relative read abundance is computed
#' afterwards by [dv_prepare()] with `dv_spec(weight_type = "rra")`, over the
#' reads that were kept. Raw reads are expected to be whole numbers (other
#' values give a warning). With `blanks`, the `reads` column holds the reads
#' left after the subtraction, which are no longer whole numbers where a
#' blank count was shared among several rows of a taxon.
#'
#' @param data A long data.frame, one row per taxon in a sample (e.g. from
#'   [dv_wide_to_long()], optionally after [dv_parse_lineage()] or a join with a
#'   lineage table).
#' @param sample Column with the sample (stomach, scat) identifier.
#' @param reads Column with the read counts.
#' @param exclude Optional character vector of taxa to remove: names matched
#'   against `match_cols`.
#' @param match_cols Columns compared with `exclude` (and used to decide that a
#'   record is unresolved). Default: the rank columns present in `data`
#'   (kingdom to species) and `prey_name`, when they exist.
#' @param drop_unresolved Remove records with no name in any of `match_cols`
#'   (default `FALSE`).
#' @param blanks Optional identifiers (values of `sample`) of the negative
#'   controls.
#' @param taxon With `blanks` or `min_taxon_share`, the column that
#'   identifies a taxon across samples (default `"prey_name"`).
#' @param min_sample_reads Minimum number of remaining reads for a sample to
#'   be kept (default 0: no depth threshold).
#' @param min_taxon_share Minimum share of all remaining reads, pooled over
#'   samples, for a taxon to be kept (default 0: no dataset-wide threshold).
#' @param min_reads Minimum number of reads for a record to be kept
#'   (default 1: every non-zero record). When `reads` holds shares or
#'   percentages (values that are not whole numbers), read thresholds do not
#'   apply: the default then keeps every non-zero record, and setting
#'   `min_reads` or `min_sample_reads` is an error; use `min_rra`.
#' @param min_rra Minimum share of the sample's remaining reads for a record
#'   to be kept (default 0: no proportional threshold).
#' @param verbose Print the log.
#' @return `data` without the removed records (and without the control
#'   samples), with the attribute `"read_filter"`: a data.frame with one row
#'   per step (`step`, `records_removed`, `reads_removed`, `samples_emptied`)
#'   and, as its own attributes, `"removed"` (the removed records, with the
#'   step that removed them), `"samples_lost"` and, with `blanks`,
#'   `"blank_max"` (the reads subtracted for each taxon found in a control).
#' @references Deagle, B. E. et al. (2019). Counting with DNA in metabarcoding
#'   studies: how should we convert sequence reads to dietary data? *Molecular
#'   Ecology*, 28, 391-406. \doi{10.1111/mec.14734}
#'
#'   Littleford-Colquhoun, B. L. et al. (2022). The precautionary principle
#'   and dietary DNA metabarcoding: commonly used abundance thresholds change
#'   ecological interpretation. *Molecular Ecology*, 31, 1615-1626.
#'   \doi{10.1111/mec.16352}
#' @seealso [dv_wide_to_long()], [dv_parse_lineage()], [dv_compare_methods()].
#' @examples
#' # COI reads from 185 redfish stomachs (see ?gsl_redfish_dna)
#' d <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
#' clean <- dv_filter_reads(d, sample = "sample_id", reads = "reads",
#'   exclude = c("Sebastes",                  # the predator's own DNA
#'               "Nematoda",                  # parasites (Anisakis)
#'               "Fungi", "Insecta", "Mammalia", "Chromista"),
#'   drop_unresolved = TRUE, min_sample_reads = 1000, min_rra = 0.01)
#' attr(clean, "read_filter")
#'
#' # negative controls: the largest count of each taxon in a blank is
#' # subtracted everywhere
#' x <- data.frame(sample = c("s1", "s1", "s2", "blank1"),
#'                 prey_name = c("Calanus", "Homo sapiens", "Calanus", "Homo sapiens"),
#'                 reads = c(500, 40, 300, 25))
#' dv_filter_reads(x, "sample", "reads", blanks = "blank1")
#' @export
dv_filter_reads <- function(data, sample, reads, exclude = NULL,
                           match_cols = NULL, drop_unresolved = FALSE,
                           blanks = NULL, taxon = "prey_name",
                           min_sample_reads = 0, min_taxon_share = 0,
                           min_reads = 1, min_rra = 0, verbose = TRUE) {
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  for (cl in c(sample, reads))
    if (!cl %in% names(data)) stop("Column `", cl, "` is not in `data`.", call. = FALSE)
  one_num <- function(x, nm, max = Inf) {
    if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < 0 || x >= max)
      stop("`", nm, "` must be one number in [0, ", max, ").", call. = FALSE)
  }
  one_num(min_reads, "min_reads"); one_num(min_sample_reads, "min_sample_reads")
  one_num(min_rra, "min_rra", 1); one_num(min_taxon_share, "min_taxon_share", 1)
  if ((length(blanks) || min_taxon_share > 0) && !taxon %in% names(data))
    stop("With `blanks` or `min_taxon_share`, `taxon` (`", taxon,
         "`) must be a column of `data`.", call. = FALSE)
  if (is.null(match_cols)) {
    match_cols <- intersect(c("kingdom", "phylum", "class", "order", "family",
                              "genus", "species", "prey_name"), names(data))
  } else {
    miss <- setdiff(match_cols, names(data))
    if (length(miss)) stop("`match_cols` not in `data`: ", paste(miss, collapse = ", "),
                           call. = FALSE)
  }
  if ((length(exclude) || drop_unresolved) && !length(match_cols))
    stop("No column to match taxa against: give `match_cols`.", call. = FALSE)

  r <- .dv_as_num(data[[reads]])
  if (any(r < 0 | is.infinite(r), na.rm = TRUE))
    stop(sum(r < 0 | is.infinite(r), na.rm = TRUE), " read count(s) are negative or ",
         "infinite in `", reads, "`.", call. = FALSE)
  frac <- !is.na(r) & r != round(r)
  if (any(frac)) {
    # shares or percentages, not reads: a threshold in reads would remove
    # every record under one "read" (most of a table in percent) without a word
    if (min_reads > 0 && min_reads != 1 || min_sample_reads > 0)
      stop("`", reads, "` holds values that are not whole numbers (shares or percentages, ",
           "not read counts), so `min_reads` and `min_sample_reads` cannot apply. ",
           "Use `min_rra` and `min_taxon_share` instead.", call. = FALSE)
    if (min_reads == 1) {
      if (!missing(min_reads))
        stop("`", reads, "` holds values that are not whole numbers (shares or ",
             "percentages, not read counts), so `min_reads` cannot apply. Use `min_rra`.",
             call. = FALSE)
      min_reads <- .Machine$double.eps    # default: keep every non-zero record
    }
    warning(sum(frac), " value(s) of `", reads, "` are not whole numbers: they are read as ",
            "shares, not read counts. Only records equal to 0 are dropped; use `min_rra` ",
            "for a threshold.", call. = FALSE)
  }
  r[is.na(r)] <- 0
  r0 <- r
  sid <- as.character(data[[sample]])
  if (anyNA(sid) || any(!nzchar(trimws(sid))))
    stop(sum(is.na(sid) | !nzchar(trimws(sid))), " record(s) have a missing or ",
         "blank `", sample, "`; give every record its sample id.", call. = FALSE)
  step <- rep(NA_character_, nrow(data))      # the step that removed each record
  blank_max <- NULL

  if (length(blanks)) {
    blanks <- as.character(blanks)
    if (!any(sid %in% blanks))
      stop("None of `blanks` is a value of the `", sample, "` column.", call. = FALSE)
    tx <- as.character(data[[taxon]])
    tx[is.na(tx)] <- "\r<unassigned>"
    is_ctrl <- sid %in% blanks
    step[is_ctrl] <- "controls"
    if (any(r0[is_ctrl] > 0)) {
      # a taxon's count in a control is its total over the control's rows
      # (several ASVs of one taxon in one blank), then the largest control
      per_ctrl <- tapply(r0[is_ctrl], list(tx[is_ctrl], sid[is_ctrl]), sum)
      blank_max <- apply(per_ctrl, 1, max, na.rm = TRUE)
      blank_max <- stats::setNames(as.numeric(blank_max), names(blank_max))
      blank_max <- blank_max[blank_max > 0]
      sub <- !is_ctrl & tx %in% names(blank_max)
      # once per sample and taxon: when a taxon has several rows in a sample
      # (several ASVs), the blank count is subtracted from their total and the
      # remainder shared among the rows in proportion to their reads
      g <- paste(sid, tx, sep = "\t")
      tot <- stats::ave(r0, g, FUN = sum)
      left <- pmax(tot - blank_max[tx], 0)
      r[sub] <- ifelse(tot[sub] > 0, r0[sub] * left[sub] / tot[sub], 0)
      step[sub & r <= 0] <- "blanks"
    }
    names(blank_max) <- sub("^\r", "", names(blank_max))
  }
  samples0 <- unique(sid[is.na(step) | step != "controls"])

  if (length(exclude)) {
    ex <- tolower(trimws(as.character(exclude)))
    hit <- rep(FALSE, nrow(data))
    for (cl in match_cols) hit <- hit | tolower(trimws(as.character(data[[cl]]))) %in% ex
    step[is.na(step) & hit] <- "exclude"
  }
  if (isTRUE(drop_unresolved)) {
    named <- rep(FALSE, nrow(data))
    for (cl in match_cols) {
      v <- as.character(data[[cl]])
      named <- named | (!is.na(v) & nzchar(trimws(v)) & v != "NA")
    }
    step[is.na(step) & !named] <- "unresolved"
  }
  if (min_sample_reads > 0) {
    keep <- is.na(step)
    depth <- tapply(r[keep], sid[keep], sum)
    shallow <- names(depth)[depth < min_sample_reads]
    step[keep & sid %in% shallow] <- "min_sample_reads"
  }
  if (min_taxon_share > 0) {
    keep <- is.na(step)
    tx2 <- as.character(data[[taxon]]); tx2[is.na(tx2)] <- "\r<unassigned>"
    pooled <- tapply(r[keep], tx2[keep], sum)
    rare <- names(pooled)[pooled / sum(pooled) < min_taxon_share]
    step[keep & tx2 %in% rare] <- "min_taxon_share"
  }
  step[is.na(step) & (r < min_reads | r <= 0)] <- "min_reads"
  if (min_rra > 0) {
    keep <- is.na(step)
    tot <- tapply(r[keep], sid[keep], sum)
    share <- ifelse(keep, r / tot[sid], NA_real_)
    step[keep & share < min_rra] <- "min_rra"
  }

  steps <- c("controls", "blanks", "exclude", "unresolved", "min_sample_reads",
             "min_taxon_share", "min_reads", "min_rra")
  kept <- is.na(step)
  left <- unique(sid[kept])
  # samples still present after step k (control samples never count)
  present_after <- function(k) {
    later <- if (k < length(steps)) steps[(k + 1L):length(steps)] else character(0)
    s <- unique(sid[(is.na(step) | step %in% later) & !(step %in% "controls")])
    length(intersect(s, samples0))
  }
  n_after <- vapply(seq_along(steps), present_after, integer(1))
  n_before <- c(length(samples0), utils::head(n_after, -1L))
  removed_reads <- function(s) {
    if (s == "blanks") return(sum(r0[!step %in% "controls"] - r[!step %in% "controls"]))
    sum(r[step %in% s])
  }
  log <- data.frame(
    step = steps,
    records_removed = vapply(steps, function(s) sum(step %in% s), integer(1)),
    reads_removed   = vapply(steps, removed_reads, numeric(1)),
    samples_emptied = as.integer(n_before - n_after),
    stringsAsFactors = FALSE, row.names = NULL)
  log$samples_emptied[log$step == "controls"] <- 0L
  if (!length(blanks)) log <- log[!log$step %in% c("controls", "blanks"), , drop = FALSE]
  rownames(log) <- NULL
  removed <- data[!kept, , drop = FALSE]
  removed$filter_step <- step[!kept]
  attr(log, "removed") <- removed
  attr(log, "samples_lost") <- setdiff(samples0, left)
  if (length(blanks)) attr(log, "blank_max") <- blank_max

  if (verbose) {
    tot_r <- sum(r0[!step %in% "controls"])
    message(sprintf("Read filter: kept %d of %d records (%.1f%% of %s reads) in %d of %d samples.",
                    sum(kept), sum(!step %in% "controls"), 100 * sum(r[kept]) / max(tot_r, 1),
                    format(tot_r, big.mark = ","), length(left), length(samples0)))
    for (i in which(log$records_removed > 0 | log$reads_removed > 0))
      message(sprintf("  %-16s %5d records, %s reads%s", log$step[i],
                      log$records_removed[i], format(log$reads_removed[i], big.mark = ","),
                      if (log$samples_emptied[i] > 0)
                        sprintf(", %d sample(s) emptied", log$samples_emptied[i]) else ""))
  }
  out <- data[kept, , drop = FALSE]
  if (length(blanks)) {
    v <- r[kept]
    out[[reads]] <- if (is.integer(data[[reads]])) as.integer(round(v)) else v
  }
  rownames(out) <- NULL
  attr(out, "read_filter") <- log
  out
}

#' Compare two diet methods applied to the same sampling units
#'
#' Diets are increasingly measured twice on the same material: visual
#' examination and DNA metabarcoding of the same stomachs, hard parts and DNA
#' of the same scats, two genetic markers on the same extracts. The useful
#' comparison is then paired: on the units examined by both methods, which
#' prey does each method detect, how often, and with what share of the diet.
#' `dv_compare_methods()` does it at one taxonomic rank, from two prepared
#' datasets that share the unit identifiers (the `stomach` column of their
#' specs), overall or within strata (`by`), with bootstrap confidence
#' intervals (`ci = TRUE`).
#'
#' Only the units present in both datasets are used (`paired = TRUE`,
#' default), so a prey seen by one method only is not an artefact of
#' different samples. The two datasets must be resolved to the same taxonomy
#' (both through WoRMS, or one lineage table), otherwise the same prey would
#' carry two labels. Labels are built from both datasets together, so a name
#' that is a homonym in either one is qualified the same way in both.
#'
#' For each taxon of the rank, the table gives:
#' \itemize{
#'   \item `fo_a`, `fo_b` - frequency of occurrence (% of the units in which
#'     each method detects it);
#'   \item `n_both`, `n_only_a`, `n_only_b` - (paired) units where both
#'     methods, only the first or only the second detect it;
#'   \item `share_a`, `share_b` - its share of each method's diet at this rank
#'     in `currency` (weight: %W for prey mass, mean RRA for reads; records:
#'     share of prey records). The shares are pooled: quantities are summed
#'     over units before dividing. For relative read abundance this is the
#'     mean of the units' compositions only when every unit sums to 1, which
#'     holds after [dv_prepare()] with `weight_type = "rra"` but no longer once
#'     prey unidentified at `rank` are left out, nor for user proportions that
#'     do not sum to 1;
#'   \item `detected_by` - `"both"`, or the label of the only method that
#'     detects it in these units.
#' }
#' With `ci = TRUE`, the units are resampled with replacement `n_boot` times
#' (the same units for both methods when paired, so the pairing is kept) and
#' percentile intervals are added: `fo_a_lo`, `fo_a_hi`, `fo_b_lo`,
#' `fo_b_hi`, `share_a_lo` ... and, for the difference `b - a`, `fo_diff`,
#' `fo_diff_lo`, `fo_diff_hi`, `share_diff`, `share_diff_lo`,
#' `share_diff_hi`. A difference whose interval excludes 0 is one the
#' sample size supports; the intervals are not adjusted for the number of
#' taxa compared.
#'
#' The attribute `"summary"` is a data.frame with one row per stratum: the
#' number of units (`n_units`), the units without any prey at this rank in
#' each method (`n_empty_a`, `n_empty_b`), the Schoener overlap of the two
#' diets (`schoener`, 1 = identical shares) and the mean Jaccard similarity of
#' the prey sets detected in each unit (`jaccard_mean`, over units with prey
#' in at least one method; paired only), with their intervals when
#' `ci = TRUE`. Each estimator is computed on the resamples where it is
#' defined: `n_boot_valid_share_a` and `n_boot_valid_share_b` count the
#' resamples in which each method has a quantity, `n_boot_valid_schoener` those
#' in which both have one, `n_boot_valid_jaccard` those with at least one prey
#' (paired only), and `n_boot_valid` is the smallest of these. A resample where
#' an estimator is undefined is left out of its interval, with a warning,
#' rather than counted as a diet of zeros.
#' Without `by`, these values are also attributes of the table.
#'
#' The comparison measures agreement between the two methods, not the
#' accuracy of either: without an independent reference, a prey found by one
#' method only is not a false detection of the other. Shares in two currencies
#' (prey mass for one method, read abundance for the other) can be compared
#' descriptively, but they do not measure the same biological quantity.
#'
#' @param a,b Two `dietview_prep` objects from [dv_prepare()].
#' @param rank The rank compared (one of the ranks of both datasets,
#'   case-insensitive). Prey not identified at that rank are left out of the
#'   detections and shares, as they cannot be matched between methods; their
#'   units still count in the denominators.
#' @param labels Names of the two methods, used in `detected_by` and in the
#'   plot (default `c("A", "B")`).
#' @param currency `"weight"` (default; %W or mean RRA, needs `weight` in both
#'   specs) or `"records"`.
#' @param by Optional column(s) of `a$data` defining strata (e.g.
#'   `"size_class"`); the comparison is made within each. With
#'   `paired = TRUE`, a unit's stratum is read from `a`.
#' @param paired Keep only the units present in both datasets (default
#'   `TRUE`). With `FALSE`, each method is summarized over all its units and
#'   the per-unit columns (`n_both`, `n_only_*`, Jaccard) are not computed.
#' @param ci Add bootstrap percentile intervals (default `FALSE`).
#' @param n_boot Number of bootstrap resamples (default 999).
#' @param conf Confidence level of the intervals (default 0.95).
#' @param seed Optional seed, for reproducible intervals. The random number
#'   state of the session is restored afterwards.
#' @param plot If `TRUE`, return a 'plotly' scatter of method `a` against
#'   method `b` (one point per taxon, the 1:1 line dashed, with the intervals
#'   as error bars when `ci = TRUE`) instead of the table. Not available with
#'   `by`: subset the data to one stratum instead.
#' @param metric For `plot = TRUE` only: which column the plot shows, `"fo"`
#'   (default, frequency of occurrence) or `"share"` (the diet share in
#'   `currency`). The table always holds both; `currency` sets the unit of
#'   the shares, `metric` only the axis of the plot.
#' @return A data.frame (with the `by` columns first) sorted by stratum and by
#'   decreasing `fo_a + fo_b`, or a plotly figure with `plot = TRUE`.
#' @seealso [dv_filter_reads()] to clean the reads first, [dv_overlap()] for
#'   overlaps between predators.
#' @references Brown-Vuillemin, S. et al. (2025). DNA metabarcoding improves
#'   the taxonomic resolution of visually determined diet composition of
#'   beaked redfish (*Sebastes* sp.). *Environmental DNA*, 7, e70045.
#'   \doi{10.1002/edn3.70045}
#' @examples
#' ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
#' # visual examination: prey mass
#' spec_v <- dv_spec(predator = "predator", stomach = "sample_id",
#'                   prey_name = "prey_name", weight = "prey_weight_g",
#'                   covariates = "size_class")
#' vis <- suppressWarnings(dv_prepare(gsl_redfish_sca, spec_v, taxonomy = "table",
#'                   lineage = gsl_redfish_lineage[c("prey_name", ranks)],
#'                   verbose = FALSE))
#' # DNA: reads, cleaned, as relative read abundance
#' d <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
#' d <- dv_filter_reads(d, "sample_id", "reads",
#'                     exclude = c("Sebastes", "Nematoda", "Fungi", "Insecta",
#'                                 "Mammalia", "Chromista"),
#'                     drop_unresolved = TRUE, min_rra = 0.01, verbose = FALSE)
#' spec_d <- dv_spec(predator = "predator", stomach = "sample_id",
#'                   prey_name = "prey_name", weight = "reads",
#'                   weight_type = "rra", covariates = "size_class")
#' dna <- dv_prepare(d, spec_d, taxonomy = "columns", verbose = FALSE)
#' # Use 59 resamples for speed here. For analysis, start with the default 999.
#' cmp <- dv_compare_methods(vis, dna, rank = "order", labels = c("Visual", "DNA"),
#'                           ci = TRUE, n_boot = 59, seed = 1)
#' head(cmp[, c("taxon", "fo_a", "fo_b", "fo_diff_lo", "fo_diff_hi")])
#' attr(cmp, "summary")
#' # within size classes
#' by_size <- dv_compare_methods(vis, dna, rank = "order", by = "size_class")
#' attr(by_size, "summary")
#' # To draw the overall comparison, set plot = TRUE in a separate call.
#' @export
dv_compare_methods <- function(a, b, rank = "family", labels = c("A", "B"),
                               currency = c("weight", "records"), by = NULL,
                               paired = TRUE, ci = FALSE, n_boot = 999,
                               conf = 0.95, seed = NULL,
                               plot = FALSE, metric = c("fo", "share")) {
  if (!inherits(a, "dietview_prep") || !inherits(b, "dietview_prep"))
    stop("`a` and `b` must be dietview_prep objects from dv_prepare().", call. = FALSE)
  currency <- match.arg(currency); metric <- match.arg(metric)
  # detections are compared unit by unit: contributions estimated by a mixing
  # model are not detections
  .dv_refuse_estimated(a, "dv_compare_methods()")
  .dv_refuse_estimated(b, "dv_compare_methods()")
  if (!is.character(labels) || length(labels) != 2L || anyNA(labels) ||
      labels[1] == labels[2])
    stop("`labels` must be two different names.", call. = FALSE)
  if (plot && length(by))
    stop("plot = TRUE draws one comparison: subset the data to one stratum ",
         "instead of using `by`.", call. = FALSE)
  if (ci) {
    if (!is.numeric(n_boot) || length(n_boot) != 1L || !is.finite(n_boot) ||
        n_boot < 50 || n_boot != round(n_boot))
      stop("`n_boot` must be one whole number of at least 50.", call. = FALSE)
    if (!is.numeric(conf) || length(conf) != 1L || !is.finite(conf) || conf <= 0 || conf >= 1)
      stop("`conf` must be one number in (0, 1).", call. = FALSE)
  }
  ra <- .dv_match_rank(rank, a$ranks); rb <- .dv_match_rank(rank, b$ranks)
  path_a <- a$ranks[seq_len(match(ra, a$ranks))]
  path_b <- b$ranks[seq_len(match(rb, b$ranks))]
  if (!identical(path_a, path_b))
    stop("The two datasets must use the same ranks down to `", rank, "`.", call. = FALSE)
  if (currency == "weight") {
    for (p in list(a, b))
      if (is.null(p$spec$weight) || !p$spec$weight %in% names(p$data))
        stop("currency = 'weight' needs `weight` in both specs; use currency = 'records'.",
             call. = FALSE)
  }
  if (length(by)) {
    miss <- setdiff(by, names(a$data))
    if (length(miss)) stop("`by` column(s) not in `a`: ", paste(miss, collapse = ", "),
                           call. = FALSE)
    if (!paired) {
      miss <- setdiff(by, names(b$data))
      if (length(miss)) stop("With paired = FALSE, `by` must also be in `b`: ",
                             paste(miss, collapse = ", "), call. = FALSE)
    }
  }

  # labels from both datasets together, so homonyms are qualified alike
  da <- a$data; db <- b$data
  both <- rbind(da[, path_a, drop = FALSE], db[, path_a, drop = FALSE])
  lab <- .dv_taxon_label(both, path_a, ra)
  lab_a <- lab[seq_len(nrow(da))]; lab_b <- lab[nrow(da) + seq_len(nrow(db))]
  ua_all <- as.character(da[[a$spec$stomach]]); ub_all <- as.character(db[[b$spec$stomach]])
  w_of <- function(d, p) {
    w <- if (currency == "weight") .dv_as_num(d[[p$spec$weight]]) else rep(1, nrow(d))
    w[is.na(w)] <- 0
    w
  }
  wa_all <- w_of(da, a); wb_all <- w_of(db, b)

  # strata: a unit's stratum label (from a; from b too when unpaired)
  strat <- function(d, u) {
    if (!length(by)) return(stats::setNames(rep("", length(unique(u))), unique(u)))
    k <- do.call(paste, c(lapply(by, function(g) as.character(d[[g]])), sep = "\r"))
    first <- !duplicated(u)
    stats::setNames(k[first], u[first])
  }
  sa <- strat(da, ua_all)
  sb <- if (paired) NULL else strat(db, ub_all)
  common <- intersect(unique(ua_all), unique(ub_all))
  if (paired) {
    if (!length(common))
      stop("No sampling unit is shared by the two datasets: check that their `stomach` ",
           "columns hold the same identifiers.", call. = FALSE)
    n_a <- length(unique(ua_all)); n_b <- length(unique(ub_all))
    if (length(common) < max(n_a, n_b))
      message(length(common), " units are shared; ", n_a - length(common),
              " units of `a` and ", n_b - length(common), " units of `b` are left out.")
    if (length(by) && all(by %in% names(db))) {
      sbb <- strat(db, ub_all)
      differ <- common[sa[common] != sbb[common]]
      if (length(differ))
        warning(length(differ), " unit(s) are in different `by` strata in `a` and `b` ",
                "(e.g. ", paste(utils::head(differ, 3), collapse = ", "),
                "); the stratum of `a` is used.", call. = FALSE)
    }
  }
  levs <- if (paired) unique(sa[common]) else union(unique(sa), unique(sb))
  levs <- levs[!is.na(levs)]
  if (length(by)) {
    # strata in the order of the factor levels (size classes stay in size
    # order), numbers in numeric order, otherwise alphabetically
    parts <- do.call(rbind, strsplit(levs, "\r", fixed = TRUE))
    parts <- matrix(parts, nrow = length(levs))
    keys <- lapply(seq_along(by), function(i) {
      v <- a$data[[by[i]]]
      lv <- if (is.factor(v)) levels(v) else .dv_level_order(v)
      match(parts[, i], lv)
    })
    levs <- levs[do.call(order, keys)]
  } else levs <- sort(levs)

  old_seed <- NULL
  if (ci && !is.null(seed)) {
    if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
      old_seed <- get(".Random.seed", envir = globalenv())
    on.exit({
      if (is.null(old_seed)) {
        if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
          rm(".Random.seed", envir = globalenv())
      } else assign(".Random.seed", old_seed, envir = globalenv())
    }, add = TRUE)
    set.seed(seed)
  }

  tabs <- list(); sums <- list()
  for (lv in levs) {
    units_a <- if (paired) common[sa[common] == lv] else names(sa)[sa == lv]
    units_b <- if (paired) units_a else names(sb)[sb == lv]
    units_a <- units_a[!is.na(units_a)]; units_b <- units_b[!is.na(units_b)]
    if (!length(units_a) || !length(units_b)) next
    res <- .dv_cmp_core(ua_all, lab_a, wa_all, units_a, ub_all, lab_b, wb_all, units_b,
                        paired, labels, ci, n_boot, conf)
    if (is.null(res)) next
    if (length(by)) {
      parts <- strsplit(lv, "\r", fixed = TRUE)[[1]]
      for (i in seq_along(by)) {
        res$table[[by[i]]] <- rep(parts[i], nrow(res$table))
        res$summary[[by[i]]] <- parts[i]
      }
      res$table <- res$table[, c(by, setdiff(names(res$table), by)), drop = FALSE]
      res$summary <- res$summary[, c(by, setdiff(names(res$summary), by)), drop = FALSE]
    }
    tabs[[length(tabs) + 1L]] <- res$table
    sums[[length(sums) + 1L]] <- res$summary
  }
  if (!length(tabs)) stop("No stratum has units in both datasets.", call. = FALSE)
  out <- do.call(rbind, tabs); rownames(out) <- NULL
  summ <- do.call(rbind, sums); rownames(summ) <- NULL
  attr(out, "labels") <- labels
  attr(out, "rank") <- ra
  attr(out, "currency") <- currency
  attr(out, "summary") <- summ
  if (!length(by)) {
    attr(out, "n_units") <- if (paired) summ$n_units else c(summ$n_units_a, summ$n_units_b)
    attr(out, "n_empty_a") <- summ$n_empty_a
    attr(out, "n_empty_b") <- summ$n_empty_b
    attr(out, "schoener") <- summ$schoener
    attr(out, "jaccard_mean") <- summ$jaccard_mean
  }
  if (!plot) return(out)
  .dv_compare_plot(out, metric)
}

# Internal: one comparison (one stratum). Builds the unit x taxon detection
# and weight matrices of each method, then the point estimates and, with ci,
# the bootstrap intervals from multinomial resampling counts of the units.
.dv_cmp_core <- function(ua_all, lab_a, wa_all, units_a, ub_all, lab_b, wb_all, units_b,
                         paired, labels, ci, n_boot, conf) {
  ok_a <- ua_all %in% units_a & !is.na(lab_a) & lab_a != "NA"
  ok_b <- ub_all %in% units_b & !is.na(lab_b) & lab_b != "NA"
  taxa <- sort(union(unique(lab_a[ok_a]), unique(lab_b[ok_b])))
  if (!length(taxa)) return(NULL)
  mat <- function(u, l, w, ok, units) {
    W <- matrix(0, length(units), length(taxa), dimnames = list(units, taxa))
    if (any(ok)) {
      s <- tapply(w[ok], list(factor(u[ok], levels = units), factor(l[ok], levels = taxa)), sum)
      s[is.na(s)] <- 0
      W[] <- s
      D <- table(factor(u[ok], levels = units), factor(l[ok], levels = taxa)) > 0
    } else D <- W > 0
    list(W = W, D = matrix(as.numeric(D), nrow(W), dimnames = dimnames(W)))
  }
  A <- mat(ua_all, lab_a, wa_all, ok_a, units_a)
  B <- mat(ub_all, lab_b, wb_all, ok_b, units_b)
  na <- length(units_a); nb <- length(units_b)
  fo <- function(D, cnt, n) 100 * as.numeric(cnt %*% D) / n
  sh <- function(W, cnt) { s <- as.numeric(cnt %*% W); if (sum(s) > 0) 100 * s / sum(s) else s * NA }
  ones_a <- rep(1, na); ones_b <- rep(1, nb)
  out <- data.frame(taxon = taxa, fo_a = fo(A$D, ones_a, na), fo_b = fo(B$D, ones_b, nb),
                    stringsAsFactors = FALSE)
  jac_u <- has_u <- NULL
  if (paired) {
    out$n_both   <- as.integer(colSums(A$D * B$D))
    out$n_only_a <- as.integer(colSums(A$D * (1 - B$D)))
    out$n_only_b <- as.integer(colSums((1 - A$D) * B$D))
    inter <- rowSums(A$D * B$D); uni <- rowSums(pmax(A$D, B$D))
    has_u <- as.numeric(uni > 0)
    jac_u <- ifelse(uni > 0, inter / pmax(uni, 1), 0)
  }
  # a method with no quantity at all (no weight, no reads) has no composition:
  # its shares stay NA instead of becoming a diet of zeros
  out$share_a <- sh(A$W, ones_a); out$share_b <- sh(B$W, ones_b)
  out$detected_by <- ifelse(out$fo_a > 0 & out$fo_b > 0, "both",
                            ifelse(out$fo_a > 0, labels[1], labels[2]))
  schoener <- function(pa, pb) {
    if (anyNA(pa) || anyNA(pb) || sum(pa) == 0 || sum(pb) == 0) return(NA_real_)
    1 - 0.5 * sum(abs(pa - pb)) / 100
  }
  summ <- data.frame(
    n_units = if (paired) na else NA_integer_,
    n_units_a = na, n_units_b = nb,
    n_empty_a = as.integer(sum(rowSums(A$D) == 0)),
    n_empty_b = as.integer(sum(rowSums(B$D) == 0)),
    schoener = schoener(out$share_a, out$share_b),
    jaccard_mean = if (paired && sum(has_u) > 0) sum(jac_u * has_u) / sum(has_u) else NA_real_)
  if (!paired) summ$n_units <- NULL

  if (ci) {
    q <- c((1 - conf) / 2, 1 - (1 - conf) / 2)
    counts <- function(n) t(vapply(seq_len(n_boot), function(i)
      tabulate(sample.int(n, n, replace = TRUE), n), numeric(n)))
    Ca <- counts(na)
    Cb <- if (paired) Ca else counts(nb)
    FA <- 100 * (Ca %*% A$D) / na; FB <- 100 * (Cb %*% B$D) / nb
    # a resample in which a method has no quantity has no composition: NA, not
    # a share of 0 (which would give Schoener 0.5 against any diet, 1 against
    # another empty one)
    norm <- function(S) { tot <- rowSums(S); S <- 100 * S / tot; S[tot <= 0, ] <- NA; S }
    SA <- norm(Ca %*% A$W); SB <- norm(Cb %*% B$W)
    qs <- function(M) apply(M, 2, function(v)
      if (all(is.na(v))) c(NA_real_, NA_real_)
      else stats::quantile(v, probs = q, names = FALSE, type = 7, na.rm = TRUE))
    add <- function(nm, M, point = NULL) {
      Q <- qs(M)
      if (!is.null(point)) out[[nm]] <<- point
      out[[paste0(nm, "_lo")]] <<- Q[1, ]; out[[paste0(nm, "_hi")]] <<- Q[2, ]
    }
    add("fo_a", FA); add("fo_b", FB)
    add("fo_diff", FB - FA, out$fo_b - out$fo_a)
    add("share_a", SA); add("share_b", SB)
    add("share_diff", SB - SA, out$share_b - out$share_a)
    sch_b <- 1 - 0.5 * rowSums(abs(SA - SB)) / 100      # NA when either is undefined
    qv <- function(v) if (all(is.na(v))) c(NA_real_, NA_real_)
                      else stats::quantile(v, q, names = FALSE, na.rm = TRUE)
    sq <- qv(sch_b)
    summ$schoener_lo <- sq[1]; summ$schoener_hi <- sq[2]
    # each estimator is defined on its own set of resamples: report each count
    valid <- c(share_a = sum(!is.na(SA[, 1])), share_b = sum(!is.na(SB[, 1])),
               schoener = sum(!is.na(sch_b)))
    if (paired) {
      den <- as.numeric(Ca %*% has_u)
      jb <- ifelse(den > 0, as.numeric(Ca %*% (jac_u * has_u)) / den, NA_real_)
      jq <- qv(jb)
      summ$jaccard_lo <- jq[1]; summ$jaccard_hi <- jq[2]
      valid["jaccard"] <- sum(!is.na(jb))
    }
    summ$n_boot <- as.integer(n_boot)
    for (v in names(valid)) summ[[paste0("n_boot_valid_", v)]] <- as.integer(valid[[v]])
    summ$n_boot_valid <- as.integer(min(valid))
    summ$conf <- conf
    if (any(valid < n_boot))
      warning("Some bootstrap resamples had nothing to compare and were left out of ",
              "the intervals (valid resamples: ",
              paste(sprintf("%s %d", names(valid), valid), collapse = ", "),
              " of ", n_boot, ").", call. = FALSE)
    keep <- c("taxon", "fo_a", "fo_a_lo", "fo_a_hi", "fo_b", "fo_b_lo", "fo_b_hi",
              "fo_diff", "fo_diff_lo", "fo_diff_hi",
              if (paired) c("n_both", "n_only_a", "n_only_b"),
              "share_a", "share_a_lo", "share_a_hi", "share_b", "share_b_lo", "share_b_hi",
              "share_diff", "share_diff_lo", "share_diff_hi", "detected_by")
    out <- out[, keep]
  }
  out <- out[order(-(out$fo_a + out$fo_b), out$taxon), , drop = FALSE]
  rownames(out) <- NULL
  list(table = out, summary = summ)
}

# Internal: scatter of method a against method b, one point per taxon, with
# the bootstrap intervals as error bars when present
.dv_compare_plot <- function(cmp, metric = "fo") {
  lab <- attr(cmp, "labels")
  xa <- if (metric == "fo") "fo_a" else "share_a"
  yb <- if (metric == "fo") "fo_b" else "share_b"
  x <- cmp[[xa]]; y <- cmp[[yb]]
  has_ci <- paste0(xa, "_lo") %in% names(cmp)
  what <- if (metric == "fo") "frequency of occurrence (%)" else
    if (attr(cmp, "currency") == "weight") "share of the diet, weight (%)" else
      "share of prey records (%)"
  top <- if (has_ci) c(cmp[[paste0(xa, "_hi")]], cmp[[paste0(yb, "_hi")]]) else c(x, y)
  lim <- c(0, max(c(top, 1), na.rm = TRUE) * 1.05)
  col <- c("#4E79A7", "#F28E2B", "#59A14F")
  grp <- factor(cmp$detected_by, levels = c("both", lab))
  txt <- sprintf("<i>%s</i><br>%s: %.1f%%<br>%s: %.1f%%", cmp$taxon, lab[1], x, lab[2], y)
  if (!is.null(cmp$n_both))
    txt <- paste0(txt, sprintf("<br>units with both: %d, %s only: %d, %s only: %d",
                               cmp$n_both, lab[1], cmp$n_only_a, lab[2], cmp$n_only_b))
  p <- plotly::plot_ly()
  p <- plotly::add_trace(p, x = lim, y = lim, type = "scatter", mode = "lines",
                         line = list(dash = "dash", color = "#999999", width = 1),
                         hoverinfo = "skip", showlegend = FALSE)
  for (k in seq_along(levels(grp))) {
    s <- which(grp == levels(grp)[k])
    if (!length(s)) next
    nm <- if (levels(grp)[k] == "both") "Both methods" else paste(levels(grp)[k], "only")
    err <- function(v, col_nm) if (!has_ci) NULL else
      list(type = "data", symmetric = FALSE, color = col[k], thickness = 1, width = 0,
           array = cmp[[paste0(col_nm, "_hi")]][s] - v[s],
           arrayminus = v[s] - cmp[[paste0(col_nm, "_lo")]][s])
    p <- plotly::add_trace(p, x = x[s], y = y[s], type = "scatter", mode = "markers",
                           name = nm, text = txt[s], hoverinfo = "text",
                           error_x = err(x, xa), error_y = err(y, yb),
                           marker = list(size = 9, color = col[k], opacity = 0.85,
                                         line = list(color = "white", width = 1)))
  }
  n_lab <- paste(unique(attr(cmp, "n_units")), collapse = " / ")
  plotly::layout(p,
    title = list(text = sprintf("%s vs %s, %s (%s units)", lab[1], lab[2],
                                attr(cmp, "rank"), n_lab),
                 font = list(size = 14)),
    xaxis = list(title = paste(lab[1], "-", what), range = lim, zeroline = FALSE),
    yaxis = list(title = paste(lab[2], "-", what), range = lim, zeroline = FALSE),
    legend = list(orientation = "h", y = -0.2))
}
