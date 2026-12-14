# Fixes from the independent audits of December 2026 that concern code
# released in 0.1.0. The same cases are tested on the development branch.

mk <- function(d, counts = FALSE, by = NULL) {
  suppressWarnings(dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                         weight = "w", count = if (counts) "n" else NULL,
                                         ranks = "family",
                                         covariates = if (is.null(by)) character(0) else by),
                              taxonomy = "columns", verbose = FALSE))
}

test_that("records without a predator are refused", {
  d <- data.frame(pred = c("cod", NA), id = c("a", "b"), family = "A", w = 1)
  expect_error(mk(d), "no predator")
})

test_that("a missing weight is not a weight of 0 in dv_foodweb() and dv_overlap()", {
  d <- data.frame(pred = "cod", id = rep(sprintf("s%02d", 1:10), each = 2),
                  family = c("A", "B"), w = rep(c(NA, 5), 10))
  f <- dv_foodweb(mk(d), rank = "family")
  expect_true(is.na(f$pct_weight[f$taxon == "A"]))
  expect_equal(f$pct_weight[f$taxon == "B"], 100)
  d2 <- d; d2$w[1] <- 5
  f2 <- dv_foodweb(mk(d2), rank = "family")
  expect_equal(f2$pct_weight[f2$taxon == "A"], 100 * 5 / 55)
})

test_that("weight is not required by the default currency", {
  d <- data.frame(pred = rep(c("cod", "hake"), each = 2), id = c("a", "a", "b", "b"),
                  family = c("A", "B", "A", "C"))
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family"), taxonomy = "columns", verbose = FALSE)
  expect_equal(dim(dv_overlap(p, rank = "family")), c(2L, 2L))
  expect_true(is.matrix(dv_foodweb(p, rank = "family", format = "matrix")))
})

test_that("a taxon with a missing ancestor is not split in two", {
  d <- data.frame(pred = "cod", id = c("s1", "s2"), prey = "Gadidae",
                  phylum = c("Chordata", NA), family = "Gadidae")
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "prey",
                             ranks = c("phylum", "family")),
                  taxonomy = "columns", verbose = FALSE)
  expect_equal(p$data$phylum, c("Chordata", "Chordata"))
  expect_equal(unname(attr(p, "lineage_completed")[["phylum"]]), 1L)
  expect_equal(dv_summary(p, rank = "family")$n_taxa, 1L)
  h <- data.frame(pred = "cod", id = c("s1", "s2"), prey = "Rossia",
                  phylum = c("Mollusca", "Bacillariophyta"), genus = "Rossia")
  ph <- dv_prepare(h, dv_spec(predator = "pred", stomach = "id", prey_name = "prey",
                              ranks = c("phylum", "genus")),
                   taxonomy = "columns", verbose = FALSE)
  expect_equal(dv_summary(ph, rank = "genus")$n_taxa, 2L)
})

test_that("dv_build_tree(): unweighed nodes have no weight share, negatives are refused", {
  df <- data.frame(phylum = c("A", "B", "C"), w = c(2, NA, 6))
  tr <- dv_build_tree(df, "phylum", weight_col = "w")
  expect_true(is.na(tr$pct_w[tr$label == "B"]))
  expect_equal(sum(tr$pct_w, na.rm = TRUE), 100)
  df$w[1] <- -1
  expect_error(dv_build_tree(df, "phylum", weight_col = "w"), "nonnegative")
})

test_that("dv_spec() refuses duplicated ranks and one column with two roles", {
  expect_error(dv_spec(predator = "p", stomach = "s", prey_name = "n",
                       ranks = c("family", "Family")), "unique")
  expect_error(dv_spec(predator = "p", stomach = "s", prey_name = "n", weight = "x", count = "x"),
               "two roles")
})

test_that("strata follow the natural order of their levels", {
  expect_equal(DietView:::.dv_strata_levels(c(10, 2, 1, NA), show_na = TRUE), c("1", "2", "10", "NA"))
  expect_equal(DietView:::.dv_level_order(c("10", "9", "1")), c("1", "9", "10"))
})

test_that("dv_resolution() refuses a grouping named like an output column", {
  d <- data.frame(pred = "cod", id = "a", family = "A", w = 1, weight = "x")
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family", covariates = "weight"),
                  taxonomy = "columns", verbose = FALSE)
  expect_error(dv_resolution(p, by = "weight"), "output columns")
})

test_that("dv_check_lineage() checks max_dist", {
  expect_error(dv_check_lineage(data.frame(family = "A"), ranks = "family", max_dist = NA),
               "max_dist")
})
