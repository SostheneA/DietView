test_that("composition retains provenance and rejects ambiguous keys", {
  d <- data.frame(pred = "cod", id = c("a", "b", "c"),
                  family = c("Gadidae", "Gadidae", "Clupeidae"), w = c(2, 1, 3))
  s <- dv_spec("pred", "id", prey_name = "family", ranks = "family", weight = "w")
  p <- dv_prepare(d, s, taxonomy = "columns", verbose = FALSE)
  r <- dv_composition(p, rank = "family")
  expect_s3_class(r, "dv_result")
  expect_identical(dv_provenance(r[1, , drop = FALSE]), dv_provenance(r))
  expect_named(dv_provenance(r, "table"), c("field", "value"))
  expect_equal(sum(r$estimate[r$metric == "pct_weight"]), 100)
  p$data$pred <- c("cod\rA", "cod", "cod")
  expect_error(dv_composition(p, rank = "family"), "Carriage return")
})
