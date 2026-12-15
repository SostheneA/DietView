# Guard behaviours shared with the stable branch.

test_that("weight is not required by the default currency", {
  d <- data.frame(pred = rep(c("cod", "hake"), each = 2), id = c("a", "a", "b", "b"),
                  family = c("A", "B", "A", "C"))
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family"), taxonomy = "columns", verbose = FALSE)
  expect_equal(dim(dv_overlap(p, rank = "family")), c(2L, 2L))
  expect_true(is.matrix(dv_foodweb(p, rank = "family", format = "matrix")))
})

test_that("dv_build_tree(): unweighed nodes have no weight share, negatives are refused", {
  df <- data.frame(phylum = c("A", "B", "C"), w = c(2, NA, 6))
  tr <- dv_build_tree(df, "phylum", weight_col = "w")
  expect_true(is.na(tr$pct_w[tr$label == "B"]))
  expect_equal(sum(tr$pct_w, na.rm = TRUE), 100)
  df$w[1] <- -1
  expect_error(dv_build_tree(df, "phylum", weight_col = "w"), "nonnegative")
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
