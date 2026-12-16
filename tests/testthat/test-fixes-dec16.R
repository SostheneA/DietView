# Fixes of 16 December 2026, also on the development branch.
test_that("food-web matrix: unmeasured prey are NA, absent prey are 0", {
  d <- data.frame(pred = rep(c("cod", "hake"), each = 2), id = c("s1", "s1", "s2", "s2"),
                  family = c("A", "B", "B", "C"), w = c(1, NA, 2, 3))
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             weight = "w", ranks = "family"), taxonomy = "columns", verbose = FALSE)
  m <- dv_foodweb(p, format = "matrix", currency = "weight")
  expect_true(is.na(m["cod", "B"]))
  expect_equal(m["cod", "C"], 0)
  expect_equal(m["cod", "A"], 100)
})

test_that("grouping columns named like outputs and bad min_stomachs are refused", {
  d <- data.frame(pred = "cod", id = c("s1", "s2"), family = "A", taxon = "x")
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family", covariates = "taxon"),
                  taxonomy = "columns", verbose = FALSE)
  expect_error(dv_foodweb(p, by = "taxon"), "output columns")
  for (x in list(0, -1, NA_real_, Inf, 1.5, c(1, 2)))
    expect_error(dv_overlap(p, min_stomachs = x), "positive whole")
})

test_that("dv_size_diet() works without weights, by default", {
  d <- data.frame(pred = "cod", id = rep(paste0("s", 1:4), each = 2),
                  family = rep(c("A", "B"), 4), size = rep(c("a", "b"), each = 4))
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family", covariates = "size"),
                  taxonomy = "columns", verbose = FALSE)
  expect_equal(nrow(dv_size_diet(p, size = "size", rank = "family", plot = FALSE)), 4)
  skip_if_not_installed("plotly")
  expect_s3_class(dv_size_diet(p, size = "size", rank = "family"), "plotly")
})
