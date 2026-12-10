#' Split a lineage string into rank columns
#'
#' Metabarcoding pipelines (QIIME 2, DADA2, mothur, SILVA, Greengenes, MIDORI,
#' BOLD, a BLAST against GenBank) report each sequence's taxonomy as one
#' string, such as `"k__Animalia; p__Arthropoda; c__Copepoda; g__Calanus;
#' s__finmarchicus"`. `dv_parse_lineage()` splits that string into one column
#' per rank, so the data can be prepared with `dv_prepare(taxonomy =
#' "columns")`, keeping the reference taxonomy the sequences were assigned
#' with (NCBI, SILVA, BOLD ...), or only the deepest name can be passed on to
#' WoRMS or GBIF.
#'
#' Two layouts are read:
#' \itemize{
#'   \item **prefixed** - each field starts with a rank code (`k__`, `d__`,
#'     `p__`, `c__`, `o__`, `f__`, `g__`, `s__`; also `k:`/`p:` and
#'     `kingdom:`); fields are placed by their code, so missing ranks are
#'     allowed. `d__` (domain) is ignored unless `"domain"` is a rank;
#'   \item **positional** - plain names in rank order (`"Animalia;Arthropoda;
#'     ..."`); the i-th field goes to the i-th rank of `ranks`.
#' }
#' `format = "auto"` uses prefixed when most strings carry rank codes. For
#' positional strings, give `ranks` in the order of the fields: MIDORI and
#' NCBI lineages start with a superkingdom, not a kingdom, so use e.g.
#' `ranks = c("domain", "phylum", "class", "order", "family", "genus",
#' "species")` and the same `ranks` in [dv_spec()].
#' Placeholders such as an empty field, `"NA"`, `"unassigned"`,
#' `"unclassified"`, `"uncultured"`, `"unidentified"`, `"unknown"`,
#' `"metagenome"` or a species written `"Genus sp."` become `NA`, so the
#' record is shown as unidentified at that rank. Trailing NCBI tax IDs
#' (`"Calanus_6836"`) and underscores (`"Calanus_finmarchicus"`) are cleaned,
#' and a species given as an epithet only (`s__finmarchicus`) is completed with
#' its genus.
#'
#' @param data A data.frame.
#' @param col Name of the column holding the lineage string.
#' @param ranks Ranks to create, coarse to fine (default the seven flagship
#'   ranks). For positional strings they must follow the order of the fields.
#' @param sep Field separator (default `";"`).
#' @param format `"auto"` (default), `"prefixed"` or `"positional"`.
#' @param taxon If not `NULL` (default `"prey_name"`), a column with the
#'   deepest identified name is added (or overwritten), ready for
#'   `dv_spec(prey_name = )`.
#' @param placeholders Lower-case values treated as "not identified".
#' @param ... Deprecated argument name `name_col`, still accepted with a
#'   warning; use `taxon`.
#' @return `data` with one column per rank (and `taxon`).
#' @seealso [dv_wide_to_long()] to reshape a sample-by-taxon table first.
#' @examples
#' x <- data.frame(asv = c("a1", "a2", "a3"), taxonomy = c(
#'   paste("k__Animalia; p__Arthropoda; c__Copepoda; o__Calanoida;",
#'         "f__Calanidae; g__Calanus; s__finmarchicus"),
#'   "k__Animalia; p__Chordata; c__Actinopteri; o__; f__; g__; s__",
#'   "Unassigned"))
#' dv_parse_lineage(x, "taxonomy")
#' # plain names in rank order, as in many BLAST or BOLD outputs
#' y <- data.frame(lin = paste("Animalia;Arthropoda;Malacostraca;Euphausiacea",
#'                             "Euphausiidae;Meganyctiphanes",
#'                             "Meganyctiphanes norvegica", sep = ";"))
#' dv_parse_lineage(y, "lin")
#' @export
dv_parse_lineage <- function(data, col,
                             ranks = c("kingdom", "phylum", "class", "order",
                                       "family", "genus", "species"),
                             sep = ";",
                             format = c("auto", "prefixed", "positional"),
                             taxon = "prey_name",
                             placeholders = c("", "na", "nan", "none", "null",
                                              "unassigned", "unclassified",
                                              "uncultured", "unidentified",
                                              "unknown", "metagenome",
                                              "environmental sample"), ...) {
  old <- .dv_renamed_args(list(...), c(name_col = "taxon"), "dv_parse_lineage")
  if ("taxon" %in% names(old)) taxon <- old$taxon
  format <- match.arg(format)
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  if (!col %in% names(data)) stop("Column `", col, "` is not in `data`.", call. = FALSE)
  s <- as.character(data[[col]])
  fields <- lapply(strsplit(ifelse(is.na(s), "", s), sep, fixed = TRUE), trimws)

  code_re <- "^([A-Za-z]+)(__|:)(.*)$"
  if (format == "auto") {
    nonempty <- !is.na(s) & nzchar(trimws(s))
    if (!any(nonempty)) {
      format <- "positional"          # nothing to parse: every rank stays NA
    } else {
      has_code <- vapply(fields, function(f) length(f) > 0 &&
                           mean(grepl(code_re, f)) >= 0.5, logical(1))
      format <- if (mean(has_code[nonempty]) >= 0.5) "prefixed" else "positional"
    }
  }
  codes <- c(d = "domain", domain = "domain", k = "kingdom", kingdom = "kingdom",
             p = "phylum", phylum = "phylum", c = "class", class = "class",
             o = "order", order = "order", f = "family", family = "family",
             g = "genus", genus = "genus", s = "species", species = "species")

  clean <- function(v) {
    v <- sub("_[0-9]+$", "", v)                    # MIDORI / NCBI "Calanus_6836"
    v <- trimws(gsub("_", " ", v))
    v <- gsub("\\s+", " ", v)
    v[tolower(v) %in% placeholders |
        grepl("^(uncultured|unidentified|unclassified|unknown)\\b", v, ignore.case = TRUE)] <- NA
    v
  }

  n <- length(s)
  out <- matrix(NA_character_, n, length(ranks), dimnames = list(NULL, ranks))
  for (i in seq_len(n)) {
    f <- fields[[i]]
    f <- f[nzchar(f) | format == "positional"]
    if (!length(f)) next
    if (format == "prefixed") {
      m <- regmatches(f, regexec(code_re, f))
      for (x in m) {
        if (length(x) < 4) next
        r <- codes[tolower(x[2])]
        if (!is.na(r) && r %in% ranks) out[i, r] <- x[4]
      }
    } else {
      k <- min(length(f), length(ranks))
      out[i, seq_len(k)] <- f[seq_len(k)]
    }
  }
  for (j in seq_along(ranks)) out[, j] <- clean(out[, j])

  if ("species" %in% ranks) {
    sp <- out[, "species"]
    # "Genus sp." / "Genus spp." / "Genus cf." are not species
    sp[grepl("\\s(sp|spp|cf|aff|nr)\\.?(\\s|$)", sp)] <- NA
    if ("genus" %in% ranks) {
      g <- out[, "genus"]
      epithet <- !is.na(sp) & !grepl(" ", sp) & !is.na(g) & grepl("^[a-z]", sp)
      sp[epithet] <- paste(g[epithet], sp[epithet])
    }
    out[, "species"] <- sp
  }

  for (r in ranks) data[[r]] <- out[, r]
  if (!is.null(taxon)) {
    deepest <- rep(NA_character_, n)
    for (r in ranks) deepest <- ifelse(!is.na(out[, r]), out[, r], deepest)
    data[[taxon]] <- deepest
  }
  data
}

#' Reshape a wide sample-by-taxon table into DietView's long format
#'
#' DNA metabarcoding (ASV/OTU tables) and counts of prey remains in scats or
#' pellets often come wide: one row per taxon and one column per sample, or the
#' reverse. `dv_wide_to_long()` turns them into the long table DietView expects,
#' one row per taxon in a sample, and joins the sample metadata (predator,
#' covariates) so the result goes straight into [dv_spec()] and
#' [dv_prepare()].
#'
#' Records with a zero or missing value are dropped (`drop_zero = TRUE`), as
#' a prey absent from a sample is not a prey record. With `collapse_by`, the
#' values of the rows that share a sample and the same `collapse_by` columns
#' (e.g. several ASVs assigned to the same species) are summed into one
#' record, so that shares of prey records and %FO count a taxon once per
#' sample.
#'
#' @param x A data.frame.
#' @param taxa_in `"rows"` (default; one row per taxon, one column per sample,
#'   the usual ASV/OTU table) or `"columns"` (one row per sample, one column
#'   per taxon).
#' @param id_cols Columns that are not counts: with `taxa_in = "rows"`, the
#'   columns describing the taxon (ASV id, lineage string, rank columns ...);
#'   with `taxa_in = "columns"`, the columns describing the sample. Every
#'   other column is read as counts.
#' @param sample Name of the sample column in the result (with
#'   `taxa_in = "columns"`, it must be one of `id_cols`). Use it as
#'   `dv_spec(stomach = )`.
#' @param value Name of the value column in the result (e.g. `"reads"`),
#'   for `dv_spec(weight = )` or `dv_spec(count = )`.
#' @param taxon With `taxa_in = "columns"`, the name of the column that
#'   receives the taxon names (the former column names).
#' @param meta Optional data.frame of sample metadata (predator, date, area,
#'   ...), joined by `sample`. A sample without metadata is kept, with a
#'   warning.
#' @param drop_zero Drop records whose value is 0 or missing (default `TRUE`).
#' @param collapse_by Optional columns defining one prey; rows sharing a
#'   sample and these columns are summed into one record.
#' @param ... Deprecated argument names (`sample_col`, `value_col`,
#'   `taxon_col`), still accepted with a warning; use `sample`, `value` and
#'   `taxon`.
#' @return A long data.frame: the taxon columns, `sample`, `value` and
#'   the metadata columns. With `collapse_by`, the other columns are kept when
#'   they hold one value within each summed group (e.g. the rank columns) and
#'   dropped otherwise (e.g. ASV ids). Samples with no record are reported in
#'   two attributes: `"empty_samples"` (every value 0) and `"missing_samples"`
#'   (every value missing), with a warning, since they are absent from the
#'   long table.
#' @seealso [dv_parse_lineage()] to split a lineage string into ranks.
#' @examples
#' # an ASV table: one row per ASV, one column per scat sample
#' asv <- data.frame(
#'   asv = c("a1", "a2", "a3"),
#'   taxonomy = c("k__Animalia;p__Chordata;c__Actinopteri;o__Gadiformes;f__Gadidae;g__Gadus;s__morhua",
#'                "k__Animalia;p__Chordata;c__Actinopteri;o__Gadiformes;f__Gadidae;g__Gadus;s__morhua",
#'                "k__Animalia;p__Arthropoda;c__Malacostraca;o__Euphausiacea;f__;g__;s__"),
#'   S1 = c(120, 30, 0), S2 = c(0, 0, 400))
#' meta <- data.frame(sample = c("S1", "S2"), predator = "grey seal",
#'                    season = c("winter", "summer"))
#' long <- dv_wide_to_long(asv, id_cols = c("asv", "taxonomy"), meta = meta,
#'                      collapse_by = "taxonomy")
#' long <- dv_parse_lineage(long, "taxonomy")
#' spec <- dv_spec(predator = "predator", stomach = "sample",
#'                 prey_name = "prey_name", weight = "reads",
#'                 weight_type = "rra", covariates = "season")
#' prep <- dv_prepare(long, spec, taxonomy = "columns", verbose = FALSE)
#' dv_rank_table(dv_tree(prep), "Phylum")
#' @export
dv_wide_to_long <- function(x, taxa_in = c("rows", "columns"), id_cols,
                         sample = "sample", value = "reads",
                         taxon = "prey_name", meta = NULL,
                         drop_zero = TRUE, collapse_by = NULL, ...) {
  old <- .dv_renamed_args(list(...), c(sample_col = "sample", value_col = "value",
                                       taxon_col = "taxon"), "dv_wide_to_long")
  if (!is.null(old$sample)) sample <- old$sample
  if (!is.null(old$value)) value <- old$value
  if (!is.null(old$taxon)) taxon <- old$taxon
  taxa_in <- match.arg(taxa_in)
  x <- as.data.frame(x, stringsAsFactors = FALSE, check.names = FALSE)
  miss <- setdiff(id_cols, names(x))
  if (length(miss)) stop("`id_cols` not in `x`: ", paste(miss, collapse = ", "), call. = FALSE)
  if (taxa_in == "columns" && !sample %in% id_cols)
    stop("With taxa_in = 'columns', `sample` (`", sample,
         "`) must be one of `id_cols`.", call. = FALSE)
  val_cols <- setdiff(names(x), id_cols)
  if (!length(val_cols)) stop("No count columns left once `id_cols` are set aside.", call. = FALSE)
  bad <- val_cols[!vapply(x[val_cols], function(v)
    is.numeric(v) || all(is.na(suppressWarnings(as.numeric(v))) == is.na(v)), logical(1))]
  if (length(bad))
    stop("These columns are not counts (add them to `id_cols`?): ",
         paste(utils::head(bad, 5), collapse = ", "), call. = FALSE)

  # the taxon key is the id column with the most distinct values (ASV id,
  # sequence ...); if it repeats, the table stacks several kinds of sample
  id_key <- id_cols[which.max(vapply(id_cols, function(cl) length(unique(x[[cl]])), 1L))]
  if (taxa_in == "rows" && anyDuplicated(x[[id_key]])) {
    nd <- sum(duplicated(x[[id_key]]))
    warning("`", id_key, "` repeats in `x` (", nd, " row(s)). If the repeated ",
            "rows belong to different kinds of sample (stomach and sediment, say), ",
            "their columns hold different samples under one name: keep one kind per ",
            "call.", call. = FALSE)
  }
  # samples with no record at all: every value 0 (an empty sample) or missing
  # (not analysed). They vanish from a long table, so they are reported.
  vals <- if (taxa_in == "rows") x[val_cols] else x[val_cols]
  num <- as.data.frame(lapply(vals, function(v) suppressWarnings(as.numeric(v))))
  if (taxa_in == "rows") {
    all_na <- vapply(num, function(v) all(is.na(v)), logical(1))
    all_0  <- vapply(num, function(v) !all(is.na(v)) && all(is.na(v) | v == 0), logical(1))
    ids <- val_cols
  } else {
    all_na <- apply(is.na(num), 1, all)
    all_0  <- !all_na & apply(is.na(num) | num == 0, 1, all)
    ids <- as.character(x[[sample]])
  }
  empty_ids <- ids[all_0]; na_ids <- ids[all_na]
  if (drop_zero && (length(empty_ids) || length(na_ids)))
    warning(length(empty_ids), " sample(s) have no non-zero value and ", length(na_ids),
            " have only missing values; they are not in the result (see ",
            "attr(, \"empty_samples\") and attr(, \"missing_samples\")). An empty ",
            "sample is still a sample: keep it for dv_prepare(empty = ).", call. = FALSE)

  key_name <- if (taxa_in == "rows") sample else taxon
  long <- do.call(rbind, lapply(val_cols, function(v) {
    d <- x[, id_cols, drop = FALSE]
    d[[key_name]] <- v
    d[[value]] <- suppressWarnings(as.numeric(x[[v]]))
    d
  }))
  if (drop_zero) long <- long[!is.na(long[[value]]) & long[[value]] != 0, , drop = FALSE]

  if (!is.null(collapse_by)) {
    miss <- setdiff(collapse_by, names(long))
    if (length(miss)) stop("`collapse_by` not in the data: ", paste(miss, collapse = ", "),
                           call. = FALSE)
    grp <- unique(c(sample, collapse_by))
    if (value %in% grp)
      stop("`collapse_by` cannot contain the value column `", value, "`.",
           call. = FALSE)
    # Unlike interaction()/tapply(), dplyr retains NA-valued groups.
    # The other columns are kept when they hold one value per group (rank
    # columns of the taxa being summed, say); the others (ASV ids,
    # sequences) cannot be summed and are dropped.
    others <- setdiff(names(long), c(grp, value))
    gl <- dplyr::group_by(long, dplyr::across(dplyr::all_of(grp)))
    gid <- do.call(paste, c(lapply(long[grp], as.character), sep = "\r"))
    const <- others[vapply(others, function(cl) {
      v <- paste0(is.na(long[[cl]]), "\r", as.character(long[[cl]]))
      all(tapply(v, gid, function(z) length(unique(z))) <= 1L)
    }, logical(1))]
    long <- as.data.frame(dplyr::summarise(gl,
      dplyr::across(dplyr::all_of(value), ~sum(.x, na.rm = TRUE)),
      dplyr::across(dplyr::all_of(const), ~.x[1]),
      .groups = "drop"))
  }

  if (!is.null(meta)) {
    meta <- as.data.frame(meta, stringsAsFactors = FALSE)
    if (!sample %in% names(meta))
      stop("`meta` must contain the sample column `", sample, "`.", call. = FALSE)
    if (anyDuplicated(meta[[sample]]))
      stop("`meta` must have one row per sample.", call. = FALSE)
    absent <- setdiff(unique(as.character(long[[sample]])), as.character(meta[[sample]]))
    if (length(absent))
      warning(length(absent), " sample(s) have no row in `meta` (e.g. ",
              paste(utils::head(absent, 3), collapse = ", "),
              "); their metadata are missing.", call. = FALSE)
    extra <- setdiff(names(meta), c(sample, names(long)))
    idx <- match(as.character(long[[sample]]), as.character(meta[[sample]]))
    for (m in extra) long[[m]] <- meta[[m]][idx]
  }
  rownames(long) <- NULL
  attr(long, "empty_samples") <- empty_ids
  attr(long, "missing_samples") <- na_ids
  long
}

#' Merge the reads of several DNA markers into one diet per sample
#'
#' Diet metabarcoding often uses two or more markers on the same samples (e.g.
#' 18S and COI, or 16S and 12S), because each one misses some prey. Stacking
#' the two read tables would count a sample twice and give the marker with more
#' reads more say. `dv_merge_markers()` turns the reads of each marker into
#' relative read abundance (RRA) within the sample, then combines the markers
#' taxon by taxon:
#' \itemize{
#'   \item `"mean"` (default): the mean of the per-marker RRA over the markers
#'     sequenced for that sample, so each marker weighs the same;
#'   \item `"max"`: the largest per-marker RRA, rescaled so the sample sums to
#'     1; a prey well amplified by one marker only is not halved.
#' }
#' A marker counts as sequenced for a sample when it has at least one read
#' there; a taxon it did not detect then contributes 0 for that marker. The
#' markers must name taxa the same way: merge at a rank both resolve (often
#' family or genus), using `taxon`.
#'
#' @param data A long data.frame, one row per taxon (or ASV) in a sample and
#'   marker, e.g. two outputs of [dv_wide_to_long()] bound with `rbind()`.
#' @param sample Column with the sample id.
#' @param marker Column naming the marker of each row.
#' @param taxon Column with the taxon to merge on. Rows of one taxon in a
#'   sample and marker (several ASVs) are summed first. A missing taxon is kept
#'   as its own unidentified group.
#' @param reads Column with the read counts.
#' @param method `"mean"` (default) or `"max"`, see Details.
#' @param keep Other columns to carry over, one value per sample (predator,
#'   site, date ...). Default: every column that holds one value within each
#'   sample.
#' @return A data.frame with one row per sample and taxon: `sample`, `taxon`,
#'   `proportion` (summing to 1 within each sample), `markers` (the markers
#'   that detected the taxon, e.g. `"18S+COI"`), one `rra_<marker>` column
#'   per marker, and the `keep` columns. The attribute `"merge_note"` holds a
#'   sentence for `dv_spec(merge_note = )`. Use it with
#'   `dv_spec(weight = "proportion", weight_type = "proportion")`.
#' @seealso [dv_wide_to_long()], [dv_filter_reads()] to clean each marker first,
#'   [dv_compare_methods()] to compare the markers.
#' @references Deagle B.E. et al. (2019) Counting with DNA in metabarcoding
#'   studies: how should we convert sequence reads to dietary data? Molecular
#'   Ecology 28: 391-406.
#' @examples
#' x <- data.frame(
#'   sample = c("s1", "s1", "s1", "s2", "s2"),
#'   marker = c("18S", "COI", "COI", "18S", "COI"),
#'   family = c("Calanidae", "Calanidae", "Gadidae", "Mysidae", "Mysidae"),
#'   reads  = c(900, 100, 300, 50, 10),
#'   predator = "cod")
#' m <- dv_merge_markers(x, sample = "sample", marker = "marker",
#'                       taxon = "family", reads = "reads")
#' m
#' attr(m, "merge_note")
#' @export
dv_merge_markers <- function(data, sample, marker, taxon, reads,
                             method = c("mean", "max"), keep = NULL) {
  method <- match.arg(method)
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  miss <- setdiff(c(sample, marker, taxon, reads), names(data))
  if (length(miss)) stop("Not in `data`: ", paste(miss, collapse = ", "), call. = FALSE)
  r <- .dv_as_num(data[[reads]])
  if (any(r < 0, na.rm = TRUE)) stop("`", reads, "` has negative values.", call. = FALSE)
  r[is.na(r)] <- 0
  sid <- as.character(data[[sample]]); mk <- as.character(data[[marker]])
  if (anyNA(sid) || anyNA(mk)) stop("Every row needs a `", sample, "` and a `", marker, "`.",
                                    call. = FALSE)
  tx <- as.character(data[[taxon]])
  tx_key <- ifelse(is.na(tx), "\r<NA>", tx)
  markers <- sort(unique(mk))
  if (length(markers) < 2L)
    warning("Only one marker (", markers, "): nothing to merge; the result is its RRA.",
            call. = FALSE)

  # reads per sample x marker x taxon, then RRA within sample x marker
  agg <- stats::aggregate(list(reads = r), list(sample = sid, marker = mk, taxon = tx_key), sum)
  tot <- stats::ave(agg$reads, agg$sample, agg$marker, FUN = sum)
  agg <- agg[tot > 0, , drop = FALSE]; tot <- tot[tot > 0]
  agg$rra <- agg$reads / tot
  # markers sequenced per sample
  seq_m <- tapply(agg$marker, agg$sample, function(z) sort(unique(z)))

  cells <- unique(agg[c("sample", "taxon")])
  wide <- matrix(0, nrow(cells), length(markers), dimnames = list(NULL, markers))
  ci <- match(paste(agg$sample, agg$taxon, sep = "\t"), paste(cells$sample, cells$taxon, sep = "\t"))
  wide[cbind(ci, match(agg$marker, markers))] <- agg$rra
  # a marker not sequenced for a sample is NA, not 0
  for (j in seq_along(markers)) {
    not_seq <- !vapply(seq_m[cells$sample], function(z) markers[j] %in% z, logical(1))
    wide[not_seq, j] <- NA
  }
  val <- if (method == "mean") rowMeans(wide, na.rm = TRUE) else apply(wide, 1, max, na.rm = TRUE)
  val <- val / stats::ave(val, cells$sample, FUN = sum)

  out <- data.frame(cells$sample, ifelse(cells$taxon == "\r<NA>", NA, cells$taxon),
                    val, stringsAsFactors = FALSE)
  names(out) <- c(sample, taxon, "proportion")
  out$markers <- apply(wide, 1, function(v) paste(markers[!is.na(v) & v > 0], collapse = "+"))
  for (j in seq_along(markers)) out[[paste0("rra_", markers[j])]] <- wide[, j]

  if (is.null(keep)) {
    cand <- setdiff(names(data), c(sample, marker, taxon, reads))
    keep <- cand[vapply(cand, function(cl) {
      v <- paste0(is.na(data[[cl]]), "\r", as.character(data[[cl]]))
      all(tapply(v, sid, function(z) length(unique(z))) <= 1L)
    }, logical(1))]
  } else {
    bad <- setdiff(keep, names(data))
    if (length(bad)) stop("`keep` not in `data`: ", paste(bad, collapse = ", "), call. = FALSE)
  }
  idx <- match(out[[sample]], sid)
  for (cl in keep) out[[cl]] <- data[[cl]][idx]
  out <- out[order(out[[sample]], -out$proportion), , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "merge_note") <- paste0(paste(markers, collapse = " and "), " merged at ", taxon,
    ": ", if (method == "mean") "mean" else "largest", " of the per-marker relative read ",
    "abundance within each sample", if (method == "max") ", rescaled to sum to 1", "")
  out
}
