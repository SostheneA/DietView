# Audit before 0.2.0: fixes found by simulation and line-by-line review.

size_prep <- function(weight_type = "mass") {
  d <- data.frame(st = rep(paste0("s", 1:6), each = 2),
                  family = rep(c("Gadidae", "Pandalidae"), 6),
                  w = c(2, 1, 3, 1, 1, 1, 4, 2, 2, 2, 1, 3) / 10,
                  pred = "P", size = rep(c("small", "large"), each = 6),
                  stringsAsFactors = FALSE)
  if (weight_type %in% c("estimated", "proportion")) d$w <- d$w / ave(d$w, d$st, FUN = sum)
  d$kingdom <- "Animalia"; d$phylum <- "X"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA
  dv_prepare(d, dv_spec(predator = "pred", stomach = "st", prey_name = "family",
                        weight = "w", weight_type = weight_type, covariates = "size"),
             taxonomy = "columns", gaps = "keep", verbose = FALSE)
}

test_that("dv_size_diet labels the axis with the declared quantity", {
  lab <- function(wt) {
    f <- dv_size_diet(size_prep(wt), size = "size", rank = "family")
    b <- plotly::plotly_build(f)$x$layout
    paste(unlist(b[grepl("^yaxis", names(b))]), collapse = " ")
  }
  expect_match(lab("mass"), "prey weight")
  expect_match(lab("volume"), "prey volume")
  expect_match(lab("proportion"), "given by the user")
  expect_match(lab("estimated"), "Estimated contribution")
})

test_that("estimated contributions: no presence shares in dv_foodweb or dv_size_diet", {
  p <- size_prep("estimated")
  fw <- dv_foodweb(p, rank = "family")
  expect_true(all(is.na(fw$pct_fo)) && all(is.na(fw$pct_records)))
  expect_false(anyNA(fw$pct_weight))
  expect_error(dv_size_diet(p, size = "size", rank = "family", currency = "records"),
               "presence")
  # mass data keep both
  fw2 <- dv_foodweb(size_prep("mass"), rank = "family")
  expect_false(anyNA(fw2$pct_fo))
})

test_that("the network denominator states the min_fo filter as applied", {
  p <- size_prep()
  expect_match(dv_provenance(dv_network_metrics(p, rank = "family"))$denominator,
               "%FO > 0", fixed = TRUE)
  expect_match(dv_provenance(dv_network_metrics(p, rank = "family", min_fo = 50))$denominator,
               "%FO >= 50", fixed = TRUE)
})

test_that("Hill-2 is the inverse Simpson index and Levins' B", {
  x <- c(a = 5, b = 3, c = 2)
  ix <- DietView:::.dv_div_indices(x)
  p <- x / sum(x)
  expect_equal(ix[["hill_2"]], 1 / sum(p^2))
  expect_equal(ix[["levins_std"]], (1 / sum(p^2) - 1) / 2)
})
