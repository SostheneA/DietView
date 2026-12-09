# dv_foodweb(), dv_overlap(), dv_size_diet()

sgsl_prep <- function(preds = c("Atlantic cod", "White hake", "Winter flounder")) {
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  d <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda" &
                   sgsl_diet$predator_common %in% preds, ]
  d$size_bin <- cut(d$length_cm, seq(0, 100, 10), right = FALSE)
  spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                  prey_id = "prey_aphia_id", prey_name = "prey_name",
                  weight = "prey_weight_g", count = "prey_count",
                  covariates = c("period", "size_bin"))
  dv_prepare(d, spec, taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
}

test_that("dv_foodweb() shares sum to 100 per predator and match dv_rank_table()", {
  prep <- sgsl_prep()
  fw <- dv_foodweb(prep, rank = "class")
  for (cur in c("pct_records", "pct_number", "pct_weight"))
    expect_equal(as.vector(tapply(fw[[cur]], fw$predator_common, sum)), rep(100, 3))
  cod <- prep; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
  rt <- dv_rank_table(dv_build_tree(cod$data, cod$ranks, weight_col = "prey_weight_g"), "class")
  ref <- tapply(rt$pct_w, rt$label, sum)
  got <- fw[fw$predator_common == "Atlantic cod", ]
  expect_equal(got$pct_weight, as.vector(ref[got$taxon]))
  # %FO: share of the predator's stomachs holding the prey
  n_st <- length(unique(cod$data$stomach_id))
  mal <- unique(cod$data$stomach_id[cod$data$class %in% "Malacostraca"])
  expect_equal(got$pct_fo[got$taxon == "Malacostraca"], 100 * length(mal) / n_st)
})

test_that("dv_foodweb() keeps or drops the unidentified material", {
  prep <- sgsl_prep()
  with_na <- dv_foodweb(prep, rank = "family")
  no_na <- dv_foodweb(prep, rank = "family", include_na = FALSE)
  expect_true("NA" %in% with_na$taxon)
  expect_false("NA" %in% no_na$taxon)
  expect_equal(as.vector(tapply(no_na$pct_weight, no_na$predator_common, sum)), rep(100, 3))
  # the denominator of %FO still counts every stomach
  expect_equal(unique(no_na$n_total[no_na$predator_common == "White hake"]),
               length(unique(prep$data$stomach_id[prep$data$predator_common == "White hake"])))
})

test_that("dv_foodweb(format = 'matrix') is the long table spread", {
  prep <- sgsl_prep()
  m <- dv_foodweb(prep, rank = "class", format = "matrix", currency = "records")
  fw <- dv_foodweb(prep, rank = "class")
  expect_equal(sort(rownames(m)), sort(unique(fw$predator_common)))
  expect_equal(unname(rowSums(m)), rep(100, nrow(m)))
  i <- which(fw$predator_common == "White hake")[1]
  expect_equal(m["White hake", fw$taxon[i]], fw$pct_records[i])
  expect_equal(as.vector(attr(m, "n_stomachs")["White hake"]), fw$n_total[i])
  mb <- dv_foodweb(prep, rank = "class", by = "period", format = "matrix")
  expect_true(all(grepl(" \\| ", rownames(mb))))
})

test_that("dv_overlap() is symmetric, bounded, and matches the formulas", {
  prep <- sgsl_prep()
  o <- dv_overlap(prep, rank = "family")
  expect_equal(o, t(o))
  expect_true(all(o >= 0 & o <= 1 + 1e-12))
  expect_equal(unname(diag(o)), rep(1, nrow(o)))
  m <- dv_foodweb(prep, rank = "family", include_na = FALSE, format = "matrix") / 100
  a <- m["Atlantic cod", ]; b <- m["White hake", ]
  expect_equal(o["Atlantic cod", "White hake"], 1 - 0.5 * sum(abs(a - b)))
  op <- dv_overlap(prep, rank = "family", index = "pianka")
  expect_equal(op["Atlantic cod", "White hake"], sum(a * b) / sqrt(sum(a^2) * sum(b^2)))
  # a stratum of one predator
  cod <- prep; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
  expect_equal(dim(dv_overlap(cod, rank = "family", group = "period")), c(2L, 2L))
  expect_error(dv_overlap(cod, rank = "family"), "Fewer than two")
  expect_error(dv_overlap(prep, currency = "fo"), "should be one of")
})

test_that("dv_size_diet() orders size classes and draws one bar per class", {
  prep <- sgsl_prep()
  cod <- prep; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
  cod$data$size_bin <- as.character(cod$data$size_bin)   # order from the labels
  tb <- dv_size_diet(cod, size = "size_bin", rank = "class", plot = FALSE)
  lev <- levels(tb$size_bin)
  lo <- as.numeric(sub("^\\[([0-9]+),.*$", "\\1", lev))
  expect_false(is.unsorted(lo))
  expect_equal(as.vector(tapply(tb$pct_weight, tb$size_bin, sum)[unique(as.character(tb$size_bin))]),
               rep(100, length(unique(tb$size_bin))))
  p <- dv_size_diet(cod, size = "size_bin", rank = "class", top = 3)
  expect_s3_class(p, "plotly")
  b <- plotly::plotly_build(p)$x$data
  expect_true(all(c("Other prey", "NA") %in% vapply(b, `[[`, "", "name")))
  expect_length(b, 5L)   # 3 prey + Other prey + NA
  expect_error(dv_size_diet(cod, rank = "class"), "Name the size column")
})


test_that("two prey drawn by dv_size_diet() never share a color", {
  # the common palette cycles through 20 colors: force a collision
  cols <- c(A = "#1f77b4", B = "#ff7f0e", C = "#1f77b4", D = "#ff7f0e", E = "#2ca02c")
  out <- DietView:::.dv_distinct_colors(cols, c("A", "C", "B", "D"))
  expect_equal(anyDuplicated(out[c("A", "C", "B", "D")]), 0L)
  expect_equal(unname(out[c("A", "B")]), c("#1f77b4", "#ff7f0e"))  # first keeps its color
  expect_equal(out[["E"]], "#2ca02c")          # labels not drawn are unchanged

  prep <- sgsl_prep()
  cod <- prep; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
  b <- plotly::plotly_build(dv_size_diet(cod, size = "size_bin", rank = "class", top = 8))$x$data
  shown <- vapply(b, function(t) t$marker$color[[1]], "")
  real <- !vapply(b, `[[`, "", "name") %in% c("Other prey", "NA")
  expect_equal(anyDuplicated(shown[real]), 0L)
})
