# Lot B: dv_composition(), dv_diversity(), dv_accumulation().
# Values checked by hand on a tiny diet, then against vegan on the sGSL data.

tiny <- function() {
  # stomach a: 2 Gadidae (10 g), 1 Calanidae (1 g)
  # stomach b: 1 Gadidae (30 g)
  # stomach c: 4 Calanidae (2 g), 1 unidentified record (1 g)
  d <- data.frame(
    st = c("a", "a", "b", "c", "c"),
    family = c("Gadidae", "Calanidae", "Gadidae", "Calanidae", NA),
    n = c(2, 1, 1, 4, 1), w = c(10, 1, 30, 2, 1), stringsAsFactors = FALSE)
  d$predator <- "cod"; d$kingdom <- "Animalia"
  d$phylum <- ifelse(d$family %in% "Gadidae", "Chordata", "Arthropoda")
  d$class <- NA; d$order <- NA; d$genus <- NA; d$species <- NA
  d$prey <- ifelse(is.na(d$family), "Unidentified", d$family)
  d
}
tiny_prep <- function() {
  dv_prepare(tiny(), dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", count = "n"),
             taxonomy = "columns", gaps = "keep", verbose = FALSE)
}
val <- function(r, prey, metric) r$estimate[r$prey == prey & r$metric == metric]

test_that("composition indices match a hand calculation", {
  r <- dv_composition(tiny_prep(), rank = "family")
  expect_s3_class(r, "dv_result")
  expect_equal(val(r, "Gadidae", "pct_fo"), 200 / 3)
  expect_equal(val(r, "Calanidae", "pct_fo"), 200 / 3)
  # shares of the identified prey: counts Gadidae 3 of 8, weights 40 of 43
  expect_equal(val(r, "Gadidae", "pct_number"), 100 * 3 / 8)
  expect_equal(val(r, "Gadidae", "pct_weight"), 100 * 40 / 43)
  expect_equal(val(r, "Gadidae", "iri"), (100 * 3 / 8 + 100 * 40 / 43) * 200 / 3)
  expect_equal(sum(r$estimate[r$metric == "pct_number"]), 100)
  # PSIRI: shares among the identified prey of each stomach (N and W averaged)
  #  a: Gadidae (2/3 + 10/11)/2, Calanidae (1/3 + 1/11)/2
  #  b: Gadidae 1
  #  c: Calanidae 1 (its only identified prey)
  g <- ((2/3 + 10/11) / 2 + 1) / 3 * 100
  ca <- ((1/3 + 1/11) / 2 + 1) / 3 * 100
  expect_equal(val(r, "Gadidae", "pct_psiri"), g)
  expect_equal(val(r, "Calanidae", "pct_psiri"), ca)
  expect_equal(unique(r$n_stomachs), 3L)
  expect_equal(unique(r$coverage), 80)
})

test_that("%PSIRI and the shares add up to 100 when unidentified records are kept", {
  r <- dv_composition(tiny_prep(), rank = "family", include_na = TRUE)
  for (m in c("pct_psiri", "pct_number", "pct_weight", "pct_records", "pct_iri"))
    expect_equal(sum(r$estimate[r$metric == m]), 100, info = m)
})

test_that("composition without counts or weights gives %FO and %records, not %PSIRI", {
  d <- tiny(); d$n <- NULL; d$w <- NULL
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- dv_composition(p, rank = "family", include_na = TRUE)
  # %PSIRI (Brown et al. 2012) is built on %N and %W: not given from records
  expect_setequal(unique(r$metric), c("pct_fo", "pct_records"))
})

test_that("bootstrap intervals hold the estimate, are reproducible and keep a prey at 0", {
  p <- tiny_prep()
  r1 <- dv_composition(p, rank = "family", ci = TRUE, n_boot = 100, seed = 3)
  r2 <- dv_composition(p, rank = "family", ci = TRUE, n_boot = 100, seed = 3)
  expect_identical(r1$lo, r2$lo)
  expect_true(all(r1$lo <= r1$estimate + 1e-9 & r1$hi >= r1$estimate - 1e-9))
  # a replicate without Gadidae gives it 0, not NA: every replicate counts
  expect_true(all(r1$n_boot_ok == 100))
  expect_match(dv_provenance(r1)$ci, "100 replicates")
})

sgsl_prep <- function() {
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
  dat <- dat[dat$predator_common %in% c("Atlantic cod", "White hake"), ]
  dv_prepare(dat, dv_spec(predator = "predator_common", stomach = "stomach_id",
                          prey_id = "prey_aphia_id", prey_name = "prey_name",
                          weight = "prey_weight_g", count = "prey_count",
                          covariates = "period"),
             taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
}

test_that("diversity indices agree with vegan", {
  skip_if_not_installed("vegan")
  p <- sgsl_prep()
  for (cur in c("weight", "number", "records")) {
    r <- dv_diversity(p, rank = "family", currency = cur)
    sv <- DietView:::.dv_share_vectors(p, "family", "predator_common", FALSE, cur)
    for (pr in names(sv)) {
      x <- sv[[pr]]; x <- x[x > 0]
      e <- function(m) r$estimate[r$predator_common == pr & r$metric == m]
      expect_equal(e("shannon"), vegan::diversity(x, "shannon"), info = paste(pr, cur))
      expect_equal(e("simpson"), vegan::diversity(x, "simpson"), info = paste(pr, cur))
      expect_equal(e("hill_2"), vegan::diversity(x, "invsimpson"), info = paste(pr, cur))
      expect_equal(e("richness"), length(x))
      expect_equal(e("levins_std"), (e("hill_2") - 1) / (length(x) - 1))
    }
  }
})

test_that("diversity of a single prey and of an even diet", {
  ix <- DietView:::.dv_div_indices
  one <- ix(c(a = 5))
  expect_equal(one[["richness"]], 1); expect_equal(one[["shannon"]], 0)
  expect_true(is.na(one[["levins_std"]]))
  even <- ix(c(a = 1, b = 1, c = 1, d = 1))
  expect_equal(even[["hill_1"]], 4); expect_equal(even[["hill_2"]], 4)
  expect_equal(even[["pielou"]], 1); expect_equal(even[["levins_std"]], 1)
  # Levins' B, the inverse Simpson index and Hill-2 are one quantity, given once
  expect_false(any(c("inv_simpson", "levins") %in% names(even)))
})

test_that("the accumulation curve and Chao2 agree with vegan", {
  skip_if_not_installed("vegan")
  p <- sgsl_prep()
  a <- dv_accumulation(p, rank = "family")
  cur <- attr(a, "curve")
  for (pr in unique(cur$predator_common)) {
    r <- DietView:::.dv_records(p, "family", "predator_common", FALSE)
    ix <- r$key == pr & !is.na(r$lab)
    st_all <- unique(r$sid[r$key == pr])
    inc <- table(factor(r$sid[ix], levels = st_all), r$lab[ix]) > 0
    sa <- vegan::specaccum(inc * 1, method = "exact")
    expect_equal(cur$expected_taxa[cur$predator_common == pr], sa$richness,
                 tolerance = 1e-8, info = pr)
    sp <- vegan::specpool(inc * 1)
    e <- function(m) a$estimate[a$predator_common == pr & a$metric == m]
    expect_equal(e("n_taxa"), sp$Species)
    expect_equal(e("chao2"), sp$chao, tolerance = 1e-8, info = pr)
  }
})

test_that("sample adequacy on a hand example", {
  # 4 stomachs; taxon x in all 4, y in 1 (a singleton), z in 2 (a doubleton)
  a <- DietView:::.dv_adequacy(f = c(4, 1, 2), n = 4)
  expect_equal(a[["n_taxa"]], 3)
  expect_equal(a[["chao2"]], 3 + (3 / 4) * 1 / (2 * 1))
  # sample coverage: 1 - Q1/U * ((n-1)Q1 / ((n-1)Q1 + 2Q2)), U = 7
  expect_equal(a[["coverage"]], 100 * (1 - 1 / 7 * (3 / (3 + 2))))
  # slope: S - E[S_3]; E[S_3] = 1 + (1 - 3/4)... computed by the exact formula
  e3 <- sum(1 - exp(lchoose(4 - c(4, 1, 2), 3) - lchoose(4, 3)))
  expect_equal(a[["slope_end"]], 3 - e3)
})

test_that("metrics respect by, min_stomachs, boot_unit and the plot option", {
  p <- sgsl_prep()
  d <- dv_diversity(p, rank = "family", by = "period", min_stomachs = 200)
  expect_true(all(d$n_stomachs >= 200))
  expect_true("period" %in% names(d))
  a <- dv_accumulation(p, rank = "order", plot = TRUE)
  expect_s3_class(attr(a, "plot"), "plotly")
  # no bootstrap interval for counts of taxa: ci = TRUE only warns
  expect_warning(a2 <- dv_accumulation(p, rank = "order", ci = TRUE, n_boot = 9),
                 "no bootstrap interval")
  expect_equal(a2$estimate, a$estimate)
  expect_false(any(c("lo", "hi") %in% names(a2)))
  expect_error(dv_composition(p, by = "nope"), "not in the data")
  expect_error(dv_diversity(tiny_prep(), currency = "fo2"), "should be one of")
})

test_that("the fast composition path agrees with the tables used elsewhere in DietView", {
  p <- sgsl_prep()
  r <- dv_composition(p, rank = "family", by = "period")
  old <- DietView:::.dv_pp_shares(DietView:::.dv_pp_table(p, "family",
                                                          c("predator_common", "period"), FALSE))
  k_old <- paste(old$predator_common, old$period, old$taxon)
  for (m in c("pct_fo", "pct_number", "pct_weight", "pct_records")) {
    x <- r[r$metric == m, ]
    k <- paste(x$predator_common, x$period, x$prey)
    expect_setequal(k, k_old)
    expect_equal(x$estimate, old[[m]][match(k, k_old)], info = m)
  }
})

test_that("a cluster bootstrap over sets runs through the metrics", {
  p <- sgsl_prep()
  cod <- p; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
  set_col <- intersect(c("set_id", "set", "haul_id", "trip_set"), names(cod$data))[1]
  skip_if(is.na(set_col))
  r <- dv_diversity(cod, rank = "family", ci = TRUE, n_boot = 30, seed = 2, boot_unit = set_col)
  expect_match(dv_provenance(r)$ci, set_col)
  expect_true(all(!is.na(r$lo[r$metric == "shannon"])))
  expect_error(dv_diversity(cod, ci = TRUE, n_boot = 30, boot_unit = "nope"), "not in the data")
})
