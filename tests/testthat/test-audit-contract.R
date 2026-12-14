# Data contract: zeros, missing values, units, estimated contributions and
# empty cases. One test per defect found in the independent audits of
# December 2026, so that none comes back.

mk <- function(d, wt = "mass", counts = FALSE, by = NULL) {
  suppressWarnings(dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                         weight = "w", count = if (counts) "n" else NULL,
                                         ranks = "family", weight_type = wt,
                                         covariates = if (is.null(by)) character(0) else by),
                              taxonomy = "columns", verbose = FALSE))
}
base4 <- function() data.frame(pred = rep(c("cod", "hake"), each = 4), id = rep(letters[1:4], each = 2),
                               family = rep(c("A", "B"), 4), w = c(100, 0, 100, 0, 0, 100, 0, 100),
                               n = 1, stringsAsFactors = FALSE)

test_that("a number stored as a factor keeps its value in dv_wide_to_long()", {
  r <- dv_wide_to_long(data.frame(asv = "a", S1 = factor("100"), S2 = factor("7")),
                       id_cols = "asv")
  expect_equal(r$reads[r$sample == "S1"], 100)
  expect_equal(r$reads[r$sample == "S2"], 7)
  expect_error(dv_wide_to_long(data.frame(asv = "a", S1 = -3), id_cols = "asv"), "negative")
  x <- data.frame(asv = "a", S1 = 1, S2 = 2); names(x)[3] <- "S1"
  expect_error(dv_wide_to_long(x, id_cols = "asv"), "duplicated column")
  expect_error(dv_wide_to_long(data.frame(reads = "a", S1 = 1), id_cols = "reads"),
               "collide")
})

test_that("reads of 0 are not detections", {
  p <- mk(base4(), "reads")
  f <- dv_foodweb(p, rank = "family")
  expect_equal(nrow(f), 2L)                       # cod/A and hake/B only
  expect_true(all(f$pct_fo == 100))
  expect_equal(p$zero_removed, 4L)
  ov <- dv_overlap(p, rank = "family", index = "jaccard")
  expect_equal(ov["cod", "hake"], 0)
  # a sample with only zeros has no detection: set aside as empty
  d <- base4(); d$w[d$id == "a"] <- 0
  p2 <- mk(d, "rra")
  expect_true("a" %in% p2$empty$id)
  expect_equal(p2$empty$reason[p2$empty$id == "a"], "no detection")
  r <- dv_composition(p2, rank = "family")
  expect_equal(r$estimate[r$pred == "cod" & r$metric == "pct_fo"], 100)  # 1 of 1 sample
})

test_that("estimated contributions are checked and never read as presences", {
  d <- data.frame(pred = "seal", id = rep(c("s1", "s2"), each = 2), family = c("A", "B"),
                  w = c(0.7, 0.3, 0.4, 0.6))
  p <- mk(d, "estimated")
  expect_error(dv_diet_matrix(p, currency = "occurrence"), "observed in guts")
  expect_error(dv_diet_matrix(p, currency = "fo"), "observed in guts")
  expect_equal(dim(dv_diet_matrix(p, rank = "family", currency = "weight")), c(2L, 2L))
  expect_error(dv_compare_methods(p, p, rank = "family"), "observed in guts")
  expect_error(dv_aggregate_rare_prey(p, threshold = 1), "observed in guts")
  expect_true(all(is.na(dv_composition(p, rank = "family")$n_with_prey)))
  tr <- dv_tree(p)
  expect_true(all(is.na(tr$pct_occ)))
  # ordered by the summed contributions (A: 1.1, B: 0.9), not by rows
  expect_equal(dv_rank_table(tr, "family")$label, c("A", "B"))
  expect_error(dv_sunburst(tr, mode = "occurrence"), "estimated")
  expect_s3_class(dv_sunburst(tr, mode = "weight"), "plotly")
  out <- tempfile(fileext = ".html"); on.exit(unlink(out), add = TRUE)
  expect_warning(dv_export_dashboard(p, out, strata = character(0), bands = c("occurrence", "weight"),
                                     self_contained = FALSE), "only the weight band")
  bad <- d; bad$w[1] <- NA
  expect_error(dv_prepare(bad, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                       weight = "w", ranks = "family", weight_type = "estimated"),
                          taxonomy = "columns", verbose = FALSE), "missing")
  zero <- d; zero$w[zero$id == "s1"] <- 0
  expect_error(dv_prepare(zero, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                        weight = "w", ranks = "family", weight_type = "estimated"),
                          taxonomy = "columns", verbose = FALSE), "all 0")
  part <- d; part$w[1] <- 0.5
  expect_warning(dv_prepare(part, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                          weight = "w", ranks = "family", weight_type = "estimated"),
                            taxonomy = "columns", verbose = FALSE), "less than 0.99")
})

test_that("a declared quantity that is not in the data is an error, not a silent drop", {
  d <- base4(); d$w <- NULL
  for (wt in c("reads", "rra", "proportion", "volume", "estimated"))
    expect_error(dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                       weight = "w", ranks = "family", weight_type = wt),
                            taxonomy = "columns", verbose = FALSE), "not in the data", info = wt)
  # prey mass stays optional
  expect_warning(dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                       weight = "w", ranks = "family"),
                            taxonomy = "columns", verbose = FALSE), "dropped from the spec")
})

test_that("records without a predator are refused", {
  d <- base4(); d$pred[1:2] <- NA
  expect_error(dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                                     ranks = "family"), taxonomy = "columns", verbose = FALSE),
               "no predator")
})

test_that("a missing weight is not a weight of 0", {
  d <- data.frame(pred = "cod", id = rep(sprintf("s%02d", 1:10), each = 2),
                  family = c("A", "B"), w = rep(c(NA, 5), 10), n = 1)
  p <- mk(d, counts = TRUE)
  expect_warning(r <- dv_composition(p, rank = "family"), "no weight")
  expect_true(is.na(r$estimate[r$prey == "A" & r$metric == "pct_weight"]))
  expect_equal(r$estimate[r$prey == "B" & r$metric == "pct_weight"], 100)
  expect_equal(r$estimate[r$prey == "A" & r$metric == "pct_number"], 50)
  # %PSIRI falls back on the counts, complete in every stomach
  expect_equal(r$estimate[r$prey == "A" & r$metric == "pct_psiri"], 50)
  expect_match(paste(dv_provenance(r)$filters, collapse = " "), "weight missing on 10 of 20")
  f <- dv_foodweb(p, rank = "family")
  expect_true(is.na(f$pct_weight[f$taxon == "A"]))
  expect_equal(f$pct_weight[f$taxon == "B"], 100)
  # a partly weighed prey: shares of the weighed records
  d2 <- d; d2$w[1] <- 5
  r2 <- suppressWarnings(dv_composition(mk(d2, counts = TRUE), rank = "family"))
  expect_equal(r2$estimate[r2$prey == "A" & r2$metric == "pct_weight"], 100 * 5 / 55)
})

test_that("%PSIRI needs counts or weights, and is NA when none is usable", {
  d <- base4(); d$w <- 0
  r <- suppressWarnings(dv_composition(mk(d), rank = "family"))
  expect_true(all(is.na(r$estimate[r$metric == "pct_psiri"])))
  d$w <- NULL
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family"), taxonomy = "columns", verbose = FALSE)
  expect_false("pct_psiri" %in% dv_composition(p, rank = "family")$metric)
})

test_that("a stomach split over two groups counts once in each group", {
  d <- data.frame(.key = c("A", "B", "B"), .lab = c("x", "x", "y"), id = c("one", "one", "two"),
                  .n = 1, .w = 1)
  a <- DietView:::.dv_agg(d, "id", TRUE, TRUE)
  expect_equal(a$n_total[a$.key == "A"], 1L)
  expect_equal(unique(a$n_total[a$.key == "B"]), 2L)
  set.seed(42)
  for (i in 1:50) {
    n <- sample(10:100, 1)
    d <- data.frame(.key = sample(c("A", "B", "C"), n, TRUE), .lab = sample(letters[1:5], n, TRUE),
                    id = sample(1:20, n, TRUE), .n = sample(1:10, n, TRUE), .w = runif(n))
    a <- DietView:::.dv_agg(d, "id", TRUE, TRUE)
    truth <- vapply(a$.key, function(k) length(unique(d$id[d$.key == k])), integer(1))
    expect_equal(a$n_total, unname(truth))
  }
})

test_that("bootstrap settings and units are checked", {
  stat <- function(d) data.frame(metric = "n", estimate = nrow(d))
  expect_error(DietView:::.dv_boot(data.frame(st = c("a", "b"), haul = c("h", NA)), stat, "st",
                                   n_boot = 10, boot_unit = "haul"), "missing or blank")
  for (nb in list(NA_real_, 10.5, Inf, c(10, 20), "100"))
    expect_error(DietView:::.dv_boot(data.frame(st = c("a", "b")), stat, "st", n_boot = nb),
                 "n_boot")
  expect_error(DietView:::.dv_boot(data.frame(st = c("a", "b")), stat, "st", n_boot = 10,
                                   conf = NA_real_), "conf")
  expect_error(DietView:::.dv_boot(data.frame(st = c("a", "b")), stat, "st", n_boot = 10,
                                   seed = "x"), "seed")
})

test_that("nothing identified gives a clear message, with or without intervals", {
  d <- base4(); d$family <- NA
  p <- mk(d)
  expect_error(dv_composition(p, rank = "family"), "nothing to compute")
  expect_error(dv_composition(p, rank = "family", ci = TRUE, n_boot = 10), "nothing to compute")
  expect_error(dv_overlap(p, rank = "family"), "no pair to compare")
  # a replicate with no identified prey counts as zeros, not an error
  d <- base4(); d$family[d$id %in% c("a", "c")] <- NA
  r <- dv_composition(mk(d), rank = "family", ci = TRUE, n_boot = 50, seed = 1)
  expect_true(all(r$n_boot_ok == 50))
})

test_that("a network with no link is empty, with a warning", {
  expect_warning(r <- dv_network_metrics(mk(base4()), rank = "family", min_fo = 101),
                 "network is empty")
  expect_equal(r$estimate[r$metric == "n_links"], 0)
  expect_null(attr(r, "nodes"))
})

test_that("numeric strata are compared in numeric order", {
  d <- base4(); d$year <- rep(c(1, 2, 10, 20), each = 2)
  t <- dv_turnover(mk(d, by = "year"), by = "year", rank = "family")
  expect_equal(unique(paste(t$level_a, t$level_b)), c("1 2", "2 10", "10 20"))
  d$year <- as.character(d$year)
  t <- dv_turnover(mk(d, by = "year"), by = "year", rank = "family")
  expect_equal(unique(paste(t$level_a, t$level_b)), c("1 2", "2 10", "10 20"))
  expect_equal(DietView:::.dv_level_order(c("b", "a", NA)), c("a", "b"))
  expect_equal(DietView:::.dv_level_order(factor(c("z", "y"), levels = c("z", "y"))), c("z", "y"))
})

test_that("the reproduction script keeps the weight type and the order of the strata", {
  d <- data.frame(pred = "seal", id = rep(paste0("s", 1:6), each = 2), family = c("A", "B"),
                  w = c(10, 5), year = rep(c(1, 2, 10), each = 4))
  p <- mk(d, "rra", by = "year")
  scr <- DietView:::dv_script(p, mode = "weight", facet = "year")
  txt <- paste(scr, collapse = "\n")
  expect_match(txt, "weight_type = wtype", fixed = TRUE)
  f <- tempfile(fileext = ".rds"); on.exit(unlink(f), add = TRUE)
  saveRDS(p, f)
  scr <- DietView:::dv_script(p, mode = "weight", facet = "year", data_file = f)
  e <- new.env()
  suppressWarnings(eval(parse(text = scr[!grepl("^sessionInfo", scr)]), envir = e))
  expect_identical(attr(e$tree, "weight_type"), "rra")
  expect_equal(names(e$panels), c("1", "2", "10"))
})

test_that("negative or infinite weights are refused by dv_build_tree()", {
  df <- data.frame(phylum = c("A", "B"), w = c(-1, 2))
  expect_error(dv_build_tree(df, "phylum", weight_col = "w"), "nonnegative and finite")
  df$w <- c(1, Inf)
  expect_error(dv_build_tree(df, "phylum", weight_col = "w"), "nonnegative and finite")
})

test_that("two empty networks have nothing rewired", {
  e0 <- data.frame(predator = character(0), prey = character(0))
  b <- DietView:::.dv_beta_pair(e0, e0)
  expect_equal(unname(b[c("n_links_a", "n_links_b", "links_shared", "links_rewired")]), c(0, 0, 0, 0))
  expect_true(is.na(b[["beta_wn"]]))
  b <- DietView:::.dv_beta_pair(data.frame(predator = "a", prey = "x"), e0)
  expect_equal(b[["links_lost"]], 1); expect_equal(b[["links_rewired"]], 0)
})

test_that("a taxon with a missing ancestor is not split in two", {
  d <- data.frame(pred = "cod", id = c("s1", "s2"), prey = "Gadidae",
                  phylum = c("Chordata", NA), family = "Gadidae")
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "prey",
                             ranks = c("phylum", "family")),
                  taxonomy = "columns", verbose = FALSE)
  expect_equal(p$data$phylum, c("Chordata", "Chordata"))
  expect_equal(unname(attr(p, "lineage_completed")[["phylum"]]), 1L)
  r <- dv_composition(p, rank = "family")
  expect_equal(r$estimate[r$metric == "pct_fo"], 100)
  expect_equal(dv_summary(p, rank = "family")$n_taxa, 1L)
  # a true homonym (two contradicting phyla) stays two taxa
  h <- data.frame(pred = "cod", id = c("s1", "s2"), prey = "Rossia",
                  phylum = c("Mollusca", "Bacillariophyta"), genus = "Rossia")
  ph <- dv_prepare(h, dv_spec(predator = "pred", stomach = "id", prey_name = "prey",
                              ranks = c("phylum", "genus")),
                   taxonomy = "columns", verbose = FALSE)
  expect_equal(dv_summary(ph, rank = "genus")$n_taxa, 2L)
  # an incomplete lineage alone is not a homonym for the labels either
  lab <- DietView:::.dv_disambiguate_taxa(data.frame(phylum = c("Chordata", NA), family = "Gadidae"),
                                          c("phylum", "family"), c("Gadidae", "Gadidae"))
  expect_equal(lab, c("Gadidae", "Gadidae"))
})

test_that("dv_parse_lineage() never overwrites its own lineage column", {
  x <- data.frame(prey_name = "k__Animalia;p__Chordata;f__Gadidae")
  expect_error(dv_parse_lineage(x, "prey_name"), "overwritten")
  y <- data.frame(lin = "k__Animalia;p__Chordata", phylum = "old")
  expect_warning(o <- dv_parse_lineage(y, "lin"), "replaced")
  expect_equal(o$phylum, "Chordata")
  expect_error(dv_parse_lineage(y, "lin", ranks = c("phylum", "phylum")), "duplicated")
})

test_that("dv_spec() refuses duplicated ranks and one column with two roles", {
  expect_error(dv_spec(predator = "p", stomach = "s", prey_name = "n",
                       ranks = c("family", "Family")), "duplicated")
  expect_error(dv_spec(predator = "p", stomach = "s", prey_name = "n", weight = "x", count = "x"),
               "two roles")
})

test_that("stomachs emptied by `exclude` are reported apart from empty ones", {
  d <- data.frame(pred = "cod", id = c("s1", "s2", "s3"), family = c("A", "Stones", "Empty"))
  p <- dv_prepare(d, dv_spec(predator = "pred", stomach = "id", prey_name = "family",
                             ranks = "family"),
                  taxonomy = "columns", empty = "Empty", exclude = "Stones", verbose = FALSE)
  s <- dv_summary(p)
  expect_equal(s$n_empty, 1L)
  expect_equal(s$n_excluded_only, 1L)
  expect_equal(s$pct_empty, round(100 / 3, 1))
})

test_that("provenance can be written next to a CSV file", {
  r <- dv_composition(mk(base4()), rank = "family")
  tb <- dv_provenance(r, "table")
  expect_named(tb, c("field", "value"))
  expect_equal(tb$value[tb$field == "rank"], "family")
})

test_that("facets and dashboard strata follow the natural order of the levels", {
  expect_equal(DietView:::.dv_strata_levels(c(10, 2, 1, NA), show_na = TRUE), c("1", "2", "10", "NA"))
  expect_equal(DietView:::.dv_strata_levels(factor(c("small", "large"), levels = c("small", "large"))),
               c("small", "large"))
})
