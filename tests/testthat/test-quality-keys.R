test_that("join keys preserve missing values and factor labels", {
  key <- DietView:::.dv_key_chr
  expect_identical(key(factor(c(" 001 ", "10", NA))), c("001", "10", NA_character_))
  expect_identical(key(c(1e5, 2.5, NA_real_)), c("100000", "2.5", NA_character_))
})

test_that("strata respect factor order and use one missing panel", {
  x <- factor(c("2", "1", "NA", "", NA), levels = c("3", "2", "1", "NA", ""))
  expect_identical(DietView:::.dv_strata_levels(x, TRUE), c("2", "1", "NA"))
  expect_identical(DietView:::.dv_strata_levels(x), c("2", "1"))
  expect_identical(DietView:::.dv_level_order(c("10", "2", "1")), c("1", "2", "10"))
})

test_that("WoRMS distinguishes no content from server errors", {
  empty <- simpleError("No Content")
  server <- simpleError("Service unavailable")
  server$status_code <- 503L
  expect_true(DietView:::.dv_is_no_match(empty))
  expect_false(DietView:::.dv_is_no_match(server))
  expect_true(DietView:::.dv_worms_try(function() stop(empty))$no_match)
  expect_true(DietView:::.dv_worms_try(function() stop(server))$failed)
})

test_that("the default operator replaces only NULL", {
  fallback <- getFromNamespace("%||%", "DietView")
  expect_identical(fallback(NULL, 7L), 7L)
  for (x in list(FALSE, 0L, "", NA_real_, character())) {
    expect_identical(fallback(x, stop("unexpected evaluation")), x)
  }
})
