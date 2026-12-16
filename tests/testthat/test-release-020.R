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

test_that("selectivity: a prey recorded but never measured is NA, not avoidance", {
  d <- data.frame(pred = "cod", id = c("s1", "s1", "s2", "s3"),
                  family = c("A", "B", "A", "C"), w = c(2, NA, 3, 1))
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             weight = "w", ranks = "family"), taxonomy = "columns", verbose = FALSE)
  av <- data.frame(family = c("A", "B", "C"), available = c(1, 1, 1))
  s <- suppressWarnings(dv_selectivity(p, av, currency = "weight"))
  expect_true(all(is.na(s$estimate[s$prey == "B"])))
  expect_false(anyNA(s$estimate[s$prey == "A"]))
  expect_warning(dv_selectivity(p, av, currency = "weight"), "never measured")
  # with records, B is a measured presence
  s2 <- suppressWarnings(dv_selectivity(p, av, currency = "records"))
  expect_false(anyNA(s2$estimate[s2$prey == "B"]))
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
  expect_error(dv_size_diet(p, size = "size", rank = "family", currency = "weight"), "weight")
})
