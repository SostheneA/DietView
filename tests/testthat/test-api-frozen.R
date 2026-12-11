# The exported argument names are part of the public API. Once 0.2.0 is on
# CRAN, renaming one breaks user scripts, so any change here must be
# deliberate: update this file, add a deprecation path and a NEWS entry.

frozen <- list(
  dv_filter_reads = c("data", "sample", "reads", "exclude", "match_cols",
                     "drop_unresolved", "blanks", "taxon", "min_sample_reads",
                     "min_taxon_share", "min_reads", "min_rra", "verbose"),
  dv_wide_to_long = c("x", "taxa_in", "id_cols", "sample", "value", "taxon",
                   "meta", "drop_zero", "collapse_by", "..."),
  dv_parse_lineage = c("data", "col", "ranks", "sep", "format", "taxon",
                       "placeholders", "..."),
  dv_compare_methods = c("a", "b", "rank", "labels", "currency", "by",
                         "paired", "ci", "n_boot", "conf", "seed", "plot",
                         "metric")
)

test_that("argument names of the DNA functions are frozen", {
  for (fn in names(frozen)) {
    expect_identical(names(formals(get(fn, envir = asNamespace("DietView")))),
                     frozen[[fn]], info = fn)
  }
})

test_that("dv_taxonomy_gbif keeps its leading arguments", {
  f <- names(formals(DietView::dv_taxonomy_gbif))
  expect_identical(f[1:6], c("keys", "ranks", "cache_dir", "fuzzy", "kingdom",
                             "min_confidence"))
})

test_that("old argument names still work, with a deprecation warning", {
  wide <- data.frame(asv = c("a1", "a2"), S1 = c(5, 0), S2 = c(1, 2))
  new <- dv_wide_to_long(wide, id_cols = "asv", sample = "scat", value = "n")
  msgs <- character()
  old <- withCallingHandlers(
    dv_wide_to_long(wide, id_cols = "asv", sample_col = "scat", value_col = "n"),
    warning = function(w) {
      msgs <<- c(msgs, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
  expect_length(msgs, 2)
  expect_true(all(grepl("deprecated", msgs)))
  expect_identical(old, new)

  x <- data.frame(lin = "k__Animalia;p__Arthropoda")
  expect_warning(o <- dv_parse_lineage(x, "lin", name_col = "nm"), "deprecated")
  expect_identical(o, dv_parse_lineage(x, "lin", taxon = "nm"))
  expect_warning(o2 <- dv_parse_lineage(x, "lin", name_col = NULL), "deprecated")
  expect_false("prey_name" %in% names(o2))
})

test_that("a misspelt argument is an error, not silently ignored", {
  wide <- data.frame(asv = "a1", S1 = 3)
  expect_error(dv_wide_to_long(wide, id_cols = "asv", sampel = "s"), "no argument")
  expect_error(dv_parse_lineage(data.frame(l = "x"), "l", nam_col = "a"),
               "no argument")
})

test_that("the exported names are the final ones", {
  ex <- getNamespaceExports("DietView")
  expect_true(all(c("dv_export_dashboard", "dv_diet_matrix", "dv_aggregate_rare_prey",
                    "dv_check_lineage", "dv_clear_cache", "dv_wide_to_long",
                    "dv_filter_reads", "dv_composition",
                    "dv_diversity", "dv_accumulation", "dv_turnover",
                    "dv_rank_sensitivity", "dv_provenance", "dv_network_metrics",
                    "dv_prey_size", "dv_selectivity") %in% ex))
  # removed from the API on 10 December (recentering): not exported
  expect_false(any(c("dv_consumption", "dv_merge_markers") %in% ex))
  expect_false(any(c("dv_build_html", "dv_matrix", "dv_aggregate_threshold",
                     "dv_lineage_check", "dv_cache_clear", "dv_from_wide",
                     "dv_read_filter") %in% ex))
})
