# A quantity that was not measured is not a zero, an identifier that is not an
# AphiaID is not truncated into one, and two stomachs are never merged.

lin_mini <- data.frame(
  name = c("Clupea harengus", "Crangon septemspinosa", "Pandalus borealis", "Teleostei"),
  kingdom = "Animalia", phylum = c("Chordata", "Arthropoda", "Arthropoda", "Chordata"),
  class = c("Teleostei", "Malacostraca", "Malacostraca", "Teleostei"),
  order = c("Clupeiformes", "Decapoda", "Decapoda", NA),
  family = c("Clupeidae", "Crangonidae", "Pandalidae", NA),
  genus = c("Clupea", "Crangon", "Pandalus", NA),
  species = c("Clupea harengus", "Crangon septemspinosa", "Pandalus borealis", NA))

prep_mini <- function(d, ...) {
  spec <- dv_spec(predator = "pred", stomach = "st", prey_name = "name", weight = "w", ...)
  suppressMessages(dv_prepare(d, spec, taxonomy = "table", lineage = lin_mini, verbose = FALSE))
}

test_that("a predator without weights gets an NA row in the food-web matrix, not zeros", {
  d <- data.frame(pred = c("cod", "cod", "hake", "hake"), st = c("c1", "c2", "h1", "h2"),
                  name = c("Clupea harengus", "Crangon septemspinosa",
                           "Clupea harengus", "Pandalus borealis"),
                  w = c(10, 5, NA, NA))
  p <- prep_mini(d)
  expect_warning(m <- dv_foodweb(p, rank = "class", format = "matrix"), "no weight recorded")
  expect_true(all(is.na(m["hake", ])))
  expect_equal(unname(m["cod", "Teleostei"]), 100 * 10 / 15)
  # a prey the predator did not eat is still a zero
  m2 <- dv_foodweb(p, rank = "species", format = "matrix", currency = "records")
  expect_equal(unname(m2["cod", "Pandalus borealis"]), 0)
})

test_that("a size class without weights is left out of the size figure", {
  d <- data.frame(pred = "cod", st = paste0("c", 1:4),
                  name = c("Clupea harengus", "Crangon septemspinosa",
                           "Clupea harengus", "Pandalus borealis"),
                  w = c(10, 5, NA, NA), size = c("small", "small", "large", "large"))
  p <- prep_mini(d)
  tb <- dv_size_diet(p, size = "size", rank = "class", plot = FALSE)
  expect_true(all(is.na(tb$pct_weight[tb$size == "large"])))
  skip_if_not_installed("plotly")
  expect_warning(dv_size_diet(p, size = "size", rank = "class"), "left out of the figure")
})

test_that("dv_summary and dv_diet_matrix report how much was measured", {
  d <- data.frame(pred = "cod", st = c("c1", "c1", "c2"),
                  name = c("Clupea harengus", "Crangon septemspinosa", "Pandalus borealis"),
                  w = c(80, NA, 20), n = c(1, 3, NA))
  p <- prep_mini(d, count = "n")
  s <- dv_summary(p)
  expect_equal(s$total_weight, 100)
  expect_equal(s$weight_coverage, round(100 * 2 / 3, 1))
  expect_equal(s$count_coverage, round(100 * 2 / 3, 1))
  m <- dv_diet_matrix(p, rank = "species", currency = "weight", include_na = FALSE)
  expect_equal(unname(attr(m, "weight_coverage")[c("c1", "c2")]), c(50, 100))
})

test_that("dv_overlap reports the identified share behind the index", {
  # A: 10% identified herring, 90% unidentified fish; B: all herring
  d <- data.frame(pred = c("A", "A", "B"), st = c("a1", "a2", "b1"),
                  name = c("Clupea harengus", "Teleostei", "Clupea harengus"),
                  w = c(10, 90, 50))
  p <- prep_mini(d)
  o <- dv_overlap(p, rank = "species")
  expect_equal(o["A", "B"], 1)
  expect_equal(unname(attr(o, "coverage")[c("A", "B")]), c(10, 100))
  o2 <- dv_overlap(p, rank = "species", include_na = TRUE)
  expect_equal(o2["A", "B"], 0.1)
  expect_equal(unname(attr(o2, "coverage")[c("A", "B")]), c(100, 100))
})

test_that("an AphiaID that is not a whole number is not truncated", {
  expect_equal(DietView:::.dv_valid_aphia(c("126417", "123.7", "-5", "abc", NA, "107649.0")),
               c(126417L, NA, NA, NA, NA, 107649L))
  d <- data.frame(pred = "cod", st = "c1", id = 123.7, name = "Clupea harengus")
  spec <- dv_spec(predator = "pred", stomach = "st", prey_id = "id", prey_name = "name")
  expect_warning(dv_validate(d, spec, quiet = TRUE), "matched by prey_name")
})

test_that("a stomach-level covariate that changes within a stomach is reported", {
  d <- data.frame(pred = "cod", st = c("c1", "c1"),
                  name = c("Clupea harengus", "Pandalus borealis"),
                  w = c(1, 2), year = c(2004, 2005))
  spec <- dv_spec(predator = "pred", stomach = "st", prey_name = "name",
                  weight = "w", covariates = "year")
  expect_warning(dv_validate(d, spec, quiet = TRUE), "more than one value within 1")
})
