# Regressions for the fixes of the December 2026 audit.

pp_prep <- function() {
  d <- sgsl_diet[sgsl_diet$item_type == "prey" &
                   sgsl_diet$predator_common %in% c("Atlantic cod", "American plaice",
                                                    "Winter flounder"), ]
  spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                  prey_id = "prey_aphia_id", prey_name = "prey_name",
                  weight = "prey_weight_g", count = "prey_count")
  suppressWarnings(dv_prepare(d, spec, taxonomy = "table", lineage = sgsl_lineage,
                              verbose = FALSE))
}

test_that("dv_overlap() leaves out a group with no weight instead of an all-zero diet", {
  p <- pp_prep()
  p$data$prey_weight_g[p$data$predator_common == "Atlantic cod"] <- NA
  expect_warning(o <- dv_overlap(p, rank = "family"), "no weight")
  expect_false("Atlantic cod" %in% rownames(o))
  expect_equal(dim(o), c(2L, 2L))
  expect_true(all(is.finite(dv_overlap(p, rank = "family", currency = "records"))))
})

test_that("dv_iri() warns for a group without weight", {
  p <- pp_prep()
  p$data$prey_weight_g[p$data$predator_common == "Atlantic cod"] <- NA
  ir <- withCallingHandlers(
    expect_warning(dv_iri(p, rank = "family"), "no prey weight"),
    warning = function(w) if (grepl("PSIRI", conditionMessage(w)))
      invokeRestart("muffleWarning"))
  expect_true(all(is.na(ir$pct_iri[ir$predator_common == "Atlantic cod"])))
})

test_that("dv_iri() warns when %PSIRI falls short of 100", {
  p <- pp_prep()
  p$data$prey_count[p$data$predator_common == "Atlantic cod"] <- NA
  expect_warning(suppressMessages(dv_iri(p, rank = "family")), "PSIRI")
})

test_that("dv_validate() warns on zero counts", {
  d <- data.frame(p = "A", s = c("1", "1"), id = c(1L, 2L), n = c(0L, 1L))
  expect_warning(dv_validate(d, dv_spec("p", "s", prey_id = "id", count = "n"),
                             quiet = TRUE), "are 0")
})

test_that("sgsl_diet has no zero counts", {
  expect_false(any(sgsl_diet$prey_count %in% 0L))
})

test_that("dv_size_diet() colors a prey as dv_palette() of the whole prep does", {
  p <- pp_prep()
<<<<<<< ours
  p$data$size_bin <- cut(p$data$length_cm, c(0, 20, 40, 200), right = FALSE)
=======
  p$data$size_bin <- dv_size_bins(p$data$length_cm, c(0, 20, 40, 200))
>>>>>>> theirs
  fig <- dv_size_diet(p, size = "size_bin", rank = "class")
  pal <- dv_palette(DietView:::.dv_fill_na(unlist(p$data[p$ranks], use.names = FALSE)))
  tr <- plotly::plotly_build(fig)$x$data
  mal <- Filter(function(t) identical(t$name, "Malacostraca"), tr)
  expect_true(length(mal) >= 1L)
  expect_identical(unname(mal[[1]]$marker$color), unname(pal["Malacostraca"]))
})
<<<<<<< ours

test_that("dashboard cards take a local photo and description, never the network", {
  prep <- example_prep()
  img <- tempfile(fileext = ".png"); on.exit(unlink(img), add = TRUE)
  # a 1 x 1 PNG
  writeBin(jsonlite::base64_dec(paste0(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA",
    "hKmMIQAAAABJRU5ErkJggg==")), img)
  pred <- unique(as.character(prep$data[[prep$spec$predator]]))[1]
  info <- stats::setNames(list(list(desc = "A test fish.", photo = img,
                                    credit = "Photo: me, CC0")), pred)
  out <- tempfile(fileext = ".html"); on.exit(unlink(out), add = TRUE)
  dv_build_html(prep, output = out, strata = character(0), species_info = info)
  h <- paste(readLines(out, warn = FALSE), collapse = "")
  expect_match(h, "data:image/png;base64,", fixed = TRUE)
  expect_match(h, "A test fish.", fixed = TRUE)
  expect_match(h, "Photo: me, CC0", fixed = TRUE)
  expect_warning(.dv_card_info(list(photo = "no/such/file.jpg"), "x"), "could not be read")
})
=======
>>>>>>> theirs
