# Lot C: new overlap indices and the long format with intervals.

ov_prep <- function() {
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
  dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake"), ]
  dv_prepare(dat, dv_spec(predator = "predator_common", stomach = "stomach_id",
                          prey_id = "prey_aphia_id", prey_name = "prey_name",
                          weight = "prey_weight_g", count = "prey_count",
                          covariates = "period"),
             taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
}

test_that("the four indices on hand examples", {
  ix <- DietView:::.dv_overlap_index
  a <- c(0.5, 0.5, 0); b <- c(0.5, 0, 0.5)
  expect_equal(ix(a, b, "schoener"), 0.5)
  expect_equal(ix(a, b, "pianka"), 0.25 / 0.5)
  expect_equal(ix(a, b, "morisita_horn"), 2 * 0.25 / (0.5 + 0.5))
  expect_equal(ix(a, b, "jaccard"), 1 / 3)
  for (i in c("schoener", "pianka", "morisita_horn", "jaccard")) {
    expect_equal(ix(a, a, i), 1, info = i)
    expect_equal(ix(c(1, 0), c(0, 1), i), 0, info = i)
  }
})

test_that("matrix and long formats give the same values", {
  p <- ov_prep()
  for (i in c("schoener", "pianka", "morisita_horn", "jaccard")) {
    m <- dv_overlap(p, rank = "family", index = i)
    l <- dv_overlap(p, rank = "family", index = i, format = "long")
    expect_s3_class(l, "dv_result")
    expect_equal(l$estimate, m[cbind(l$group_a, l$group_b)], info = i)
  }
  l <- dv_overlap(p, rank = "family", group = c("predator_common", "period"), format = "long")
  expect_equal(nrow(l), choose(6, 2))
  expect_true(all(l$coverage_a > 0 & l$coverage_a <= 100))
})

test_that("indices agree with vegan dissimilarities", {
  skip_if_not_installed("vegan")
  p <- ov_prep()
  tb <- DietView:::.dv_pp_shares(DietView:::.dv_pp_table(p, "family", "predator_common", FALSE))
  m <- tapply(tb$pct_weight / 100, list(tb$.key, tb$taxon), sum); m[is.na(m)] <- 0
  m <- m / rowSums(m)
  sch <- dv_overlap(p, rank = "family", index = "schoener")
  expect_equal(1 - as.matrix(vegan::vegdist(m, "bray")), sch[rownames(m), rownames(m)],
               ignore_attr = TRUE)
  mh <- dv_overlap(p, rank = "family", index = "morisita_horn")
  expect_equal(1 - as.matrix(vegan::vegdist(m, "horn")), mh[rownames(m), rownames(m)],
               ignore_attr = TRUE)
  ja <- dv_overlap(p, rank = "family", index = "jaccard")
  expect_equal(1 - as.matrix(vegan::vegdist(m, "jaccard", binary = TRUE)),
               ja[rownames(m), rownames(m)], ignore_attr = TRUE)
})

test_that("intervals come only in the long format, and hold the estimate", {
  p <- ov_prep()
  expect_error(dv_overlap(p, ci = TRUE), "format = \"long\"")
  l <- dv_overlap(p, rank = "family", format = "long", ci = TRUE, n_boot = 60, seed = 4)
  expect_true(all(l$lo <= l$estimate + 1e-9 & l$hi >= l$estimate - 1e-9))
  l2 <- dv_overlap(p, rank = "family", format = "long", ci = TRUE, n_boot = 60, seed = 4)
  expect_identical(l$lo, l2$lo)
  expect_match(dv_provenance(l)$reference, "Schoener")
})
