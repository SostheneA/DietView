release_prep <- function() {
  d <- data.frame(pred = rep(c("cod", "hake"), each = 2),
                  id = c("s1", "s1", "s2", "s2"), family = c("A", "B", "B", "C"),
                  w = c(1, NA, 2, 3), n = c(1, NA, 2, 3), taxon = "area")
  dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                        weight = "w", count = "n", ranks = "family", covariates = "taxon"),
             taxonomy = "columns", verbose = FALSE)
}

test_that("food-web cells distinguish absence and unmeasured prey", {
  p <- release_prep()
  for (cur in c("weight", "number")) {
    m <- dv_foodweb(p, format = "matrix", currency = cur)
    expect_true(is.na(m["cod", "B"]))
    expect_equal(m["cod", "C"], 0)
    expect_equal(m["cod", "A"], 100)
  }
  expect_error(dv_foodweb(p, by = "taxon"), "output columns")
})

test_that("Jaccard is based on recorded taxa in both output formats", {
  p <- release_prep()
  for (cur in c("weight", "number", "records")) {
    expect_equal(dv_overlap(p, currency = cur, index = "jaccard")[1, 2], 1 / 3)
    x <- dv_overlap(p, currency = cur, index = "jaccard", format = "long",
                    ci = TRUE, n_boot = 20, seed = 3)
    expect_equal(x$estimate, 1 / 3)
    expect_equal(x$n_boot_ok, 20)
  }
  for (x in list(0, -1, NA_real_, Inf, 1.5, c(1, 2)))
    expect_error(dv_overlap(p, min_stomachs = x), "positive whole")
})
